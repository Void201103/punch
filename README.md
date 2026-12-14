# PUNCH — a tribute mint on BNB Chain

PUNCH is a 10,000-piece ERC-721 tribute collection honoring Punch, the baby
Japanese macaque of Ichikawa City Zoo who found comfort in an orange
orangutan plush, and who passed away on 11 December 2026. Original artwork;
an independent tribute, not affiliated with the zoo.

- **Mint page:** https://void201103.github.io/punch/
- **Chain:** BNB Chain (BSC, chain id 56)
- **Mint price:** 0.0011 BNB per token, paid to the project contract.
  Network gas is separate and goes to BNB Chain validators — the project
  never receives gas fees. This is not a free mint.
- **Supply:** 10,000, hard-capped in the contract.
- **Access:** open to every wallet — no allowlist, no Agent ID gate.
- **Limit:** 10 mints per wallet (counts mints, not holdings).
- **Royalty:** 5% ERC-2981 to the owner. Fully transferable.
- **Variants:** Sakura Dawn, Peach Glow, Mint Meadow, Lavender Dusk,
  Sky Dream, Golden Hour, Moonlight (rarity traits in metadata).

Contract source: `contracts/Punch.sol`. Metadata: `metadata/<tokenId>`,
images: `images/<variant>.jpg`. Owner/treasury: 0xvoid.ai.

- **Contract (BNB Chain):** `0xbf38323ef15779e9d412356cbd757ae84e6223b5`
  (source verified on Sourcify, exact match). Distinguish this collection
  from same-name tokens/collections by this contract address only.
- **Deploy tx:** `0xa73804478711d44740adbd1d98747ff20f4da68ecbc7937842f0613b59174d0e`
