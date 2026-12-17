# RC4 Q07: Physical recovery from boss components

A pilot who reaches a boss below the authored expected weapon rank can earn a **temporary weapon tier pickup** by destroying an exposed non-core part. The part must be hit through the real damage resolver. The pickup starts at that part's actual location and uses the ordinary collection rules. It is not rank credit at the moment of damage and does not change career equipment or the separate choice to preserve parts for salvage.

- Eligible only in the authenticated current campaign or the current full no-save Lab. Old qualification fixtures, ordinary unlock rewards and isolated historical boss practice keep their prior rules.
- Chance follows the existing deficit curve and uses the route recovery profile's final expected rank. At or above that rank, a part does not yield this emergency recovery. The deterministic roll is keyed by attempt loot seed, terminal scene and part index, separate from ordinary kill and pity rolls.
- Only a genuine non-core part death can enqueue an opportunity. Each part can resolve once, and a boss attempt can make at most one successful offer. An existing uncollected adaptive offer takes priority; destroyed parts cannot queue future payouts or be farmed by repeated hits.
- Settle after the entire damage and contact step. Fatal or terminal victory frames cannot generate a new offer, and any pending pickup is removed when the fight ends or restarts. It never grants hull or shields, extends an exposure window, or changes boss durability.

## Verification

The native moved-recovery test now also covers 48 actual component-hit cases across all twelve terminal scenes: low, low plus fatal contact, expected and capped rank, along with physical collection and duplicate/second-part controls. Its existing campaign salvage and cold-bank checks remain intact. The optional current Lab route verifier uses accepted preboss combat and the real boss/weapon/pickup runtime in all four modes. This tests deterministic admission and isolation, not human boss difficulty.

The current Lab check reached the authored terminal in 24/24 real stage variants. Controlled low-rank strikes resolved 23 actual part-origin offers and one deterministic miss; the 23 pickups only raised rank on collision. The Lab and ordinary profiles stayed unchanged. The moved-recovery regression still recorded eight preserved career recoveries and the original non-banking miss.
