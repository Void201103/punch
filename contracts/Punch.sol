// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721Royalty.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

/// @title PUNCH
/// @notice ERC-721 tribute collection on BNB Chain, open to every wallet.
/// @dev A gentle memorial to Punch, the baby Japanese macaque of Ichikawa City
///      Zoo who found comfort in an orange orangutan plush, and who passed
///      away on 11 Dec 2026. Original artwork; not affiliated with the zoo.
///      Economics, stated plainly so nobody is misled:
///      - Mint price is 0.0011 BNB per token. That BNB is paid to THIS
///        contract (the project), NOT to the network. The owner can withdraw it.
///      - Network gas is separate: the minter pays it on top, and it goes to
///        BNB Chain validators. The project never receives any gas fees.
///      - This is therefore NOT a "free mint". Do not market it as one.
///      Max supply is 10,000. No allowlist, no Agent ID gate: any wallet may
///      mint. Tokens are fully transferable (not soulbound).
///      Secondary-sale royalty is 5% (ERC-2981) to the owner; marketplaces
///      choose whether to honor it.
contract Punch is ERC721Royalty, Ownable {
    using Strings for uint256;

    /// @notice Mint price per token, paid to this contract (the project).
    uint256 public constant MINT_PRICE = 0.0011 ether;

    /// @notice Hard cap on total supply. Cannot be raised after deploy.
    uint256 public constant MAX_SUPPLY = 10_000;

    /// @notice ERC-2981 royalty in basis points (500 = 5%).
    uint96 public constant ROYALTY_BPS = 500;

    error ZeroAddress();
    error InvalidMaxPerWallet();
    error MintIsPaused();
    error InvalidQuantity();
    error SupplyExhausted();
    error ExceedsMaxPerWallet();
    error IncorrectPayment(uint256 expected, uint256 sent);
    error NothingToWithdraw();
    error WithdrawFailed();

    /// @notice Maximum tokens one wallet may mint in total (owner-configurable).
    uint256 public maxPerWallet;

    /// @notice When true, minting is blocked (owner-only switch).
    bool public mintPaused;

    /// @notice How many tokens each wallet has minted (counts mints, not
    ///         holdings, so transferring tokens away does not restore allowance).
    mapping(address => uint256) public mintedPerWallet;

    /// @dev Next token id to assign (starts at 1; totalMinted = _nextTokenId - 1).
    uint256 private _nextTokenId = 1;

    string private _baseTokenURI;

    event Minted(address indexed minter, uint256 firstTokenId, uint256 quantity, uint256 paid);
    event BaseURIUpdated(string baseURI);
    event MaxPerWalletUpdated(uint256 maxPerWallet);
    event MintPausedUpdated(bool paused);
    event Withdrawn(address indexed to, uint256 amount);

    /// @param name_ Collection name (cannot change later).
    /// @param symbol_ Collection symbol (cannot change later).
    /// @param owner_ Owner/treasury address. Explicit parameter — NOT msg.sender —
    ///        so deployment via a factory still leaves ownership with the treasury.
    /// @param baseURI_ Base metadata URI; tokenURI = baseURI + tokenId.
    /// @param maxPerWallet_ Per-wallet mint cap (launch: 10; must be > 0).
    constructor(
        string memory name_,
        string memory symbol_,
        address owner_,
        string memory baseURI_,
        uint256 maxPerWallet_
    ) ERC721(name_, symbol_) Ownable(owner_) {
        if (owner_ == address(0)) revert ZeroAddress();
        if (maxPerWallet_ == 0) revert InvalidMaxPerWallet();
        _baseTokenURI = baseURI_;
        maxPerWallet = maxPerWallet_;
        _setDefaultRoyalty(owner_, ROYALTY_BPS);
    }

    /// @notice Mint `quantity` tokens. Open to any wallet.
    /// @dev Payment must be EXACTLY MINT_PRICE * quantity — overpayment reverts
    ///      instead of being kept. The payment stays in this contract until
    ///      the owner withdraws it. Network gas is paid by the caller on top
    ///      and goes to validators.
    function mint(uint256 quantity) external payable returns (uint256 firstTokenId) {
        if (mintPaused) revert MintIsPaused();
        if (quantity == 0) revert InvalidQuantity();
        if (totalMinted() + quantity > MAX_SUPPLY) revert SupplyExhausted();
        if (mintedPerWallet[msg.sender] + quantity > maxPerWallet) {
            revert ExceedsMaxPerWallet();
        }
        uint256 expected = MINT_PRICE * quantity;
        if (msg.value != expected) revert IncorrectPayment(expected, msg.value);

        // Effects before interactions: reserve ids and allowance first, so a
        // receiver hook cannot re-enter and mint past the caps.
        firstTokenId = _nextTokenId;
        _nextTokenId += quantity;
        mintedPerWallet[msg.sender] += quantity;

        for (uint256 i = 0; i < quantity; i++) {
            _safeMint(msg.sender, firstTokenId + i);
        }
        emit Minted(msg.sender, firstTokenId, quantity, msg.value);
    }

    function setBaseURI(string calldata baseURI_) external onlyOwner {
        _baseTokenURI = baseURI_;
        emit BaseURIUpdated(baseURI_);
    }

    function setMaxPerWallet(uint256 maxPerWallet_) external onlyOwner {
        if (maxPerWallet_ == 0) revert InvalidMaxPerWallet();
        maxPerWallet = maxPerWallet_;
        emit MaxPerWalletUpdated(maxPerWallet_);
    }

    function pauseMint() external onlyOwner {
        mintPaused = true;
        emit MintPausedUpdated(true);
    }

    function unpauseMint() external onlyOwner {
        mintPaused = false;
        emit MintPausedUpdated(false);
    }

    /// @notice Withdraw the entire contract balance to the owner. Only the
    ///         owner can call this, and funds can only ever go to the owner.
    function withdraw() external onlyOwner {
        uint256 amount = address(this).balance;
        if (amount == 0) revert NothingToWithdraw();
        (bool ok,) = payable(owner()).call{value: amount}("");
        if (!ok) revert WithdrawFailed();
        emit Withdrawn(owner(), amount);
    }

    /// @notice Total tokens minted so far.
    function totalMinted() public view returns (uint256) {
        return _nextTokenId - 1;
    }

    /// @notice Metadata URI: baseURI + tokenId.
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        if (bytes(_baseTokenURI).length == 0) return "";
        return string.concat(_baseTokenURI, tokenId.toString());
    }
}
