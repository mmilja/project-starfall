# L40 matched reaction-delay comparison

Frozen L37 reference (0 ms) and two new 1,296-flight profiles. Same exact source, starting ranks, enemy seeds, fits, aim and threat policy. Only command latency changes. These are isolated encounter outcomes, not human loss probabilities.

| Reaction | Mode | Flights | Clears | Defeats | Unfinished | Bolts | Contacts | Median end tier |
|---:|---|---:|---:|---:|---:|---:|---:|---:|
|0|Normal|432|432|0|0|2285|36|8.0|
|0|Bullet Hell|432|432|0|0|3927|26|8.0|
|0|Bullet Hell ×2|432|432|0|0|6633|27|8.0|
|150|Normal|432|432|0|0|2415|42|8.0|
|150|Bullet Hell|432|432|0|0|4052|60|8.0|
|150|Bullet Hell ×2|432|432|0|0|6853|67|8.0|
|300|Normal|432|432|0|0|2530|61|8.0|
|300|Bullet Hell|432|432|0|0|4165|88|8.0|
|300|Bullet Hell ×2|432|432|0|0|7022|122|8.0|

## Bullet Hell ×2 per primary

| Primary | 0 ms losses | 150 ms losses | 300 ms losses |
|---|---:|---:|---:|
|pulse_cannon|0/72|0/72|0/72|
|plasma_spreader|0/72|0/72|0/72|
|warden_plasma_cannon|0/72|0/72|0/72|
|flare_cannon|0/72|0/72|0/72|
|threadbeam|0/72|0/72|0/72|
|crossline_cannon|0/72|0/72|0/72|

## Accepted unshielded damage by cause

- 0 ms / Normal: Enemy contact: 27, Enemy secondary: 5, Incoming shot: 2, Tether sweep: 2
- 0 ms / Bullet Hell: Enemy contact: 18, Enemy secondary: 4, Incoming shot: 2, Tether sweep: 2
- 0 ms / Bullet Hell ×2: Enemy contact: 20, Enemy secondary: 3, Incoming shot: 2, Tether sweep: 2
- 150 ms / Normal: Enemy contact: 23, Enemy secondary: 4, Incoming shot: 13, Tether sweep: 2
- 150 ms / Bullet Hell: Enemy contact: 27, Enemy secondary: 7, Incoming shot: 24, Tether sweep: 2
- 150 ms / Bullet Hell ×2: Enemy contact: 21, Enemy secondary: 6, Incoming shot: 34, Tether sweep: 2, Unblockable shot: 4
- 300 ms / Normal: Enemy contact: 20, Enemy secondary: 7, Incoming shot: 30, Tether sweep: 2, Unblockable shot: 2
- 300 ms / Bullet Hell: Enemy contact: 15, Enemy secondary: 4, Incoming shot: 67, Tether sweep: 2
- 300 ms / Bullet Hell ×2: Enemy contact: 11, Enemy secondary: 4, Incoming shot: 99, Tether sweep: 4, Unblockable shot: 4

No player or enemy balance changes. A delayed command after the encounter ends is discarded.
Do not relabel unfinished, escaped enemies or accepted damage as a defeat.
