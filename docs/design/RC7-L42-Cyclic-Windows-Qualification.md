# RC7 L42 cyclic and audio Windows playtest

Extract the ZIP and open `ProjectStarfall.exe`. Use Campaign → Normal → Orbital Defense for your first flight. The candidate uses separate RC7 L42 Cyclic saves and does not change ordinary or earlier private saves.

- **Gameplay:** independent enemies now fly recurring attack paths until destroyed. Formations retain deliberate withdrawal behavior. Five hazard channels can expand to eight on prolonged independent encounters, with the existing safe-path checks. The L42 shared balance and enemy roster remain intact.
- **Audio:** 13 original music loops cover the main menu, six sectors and six flagship fights, with separate sound effects and live music transitions.
- **Verified:** Windows native launch and Retry; 48 exact certified source cases; 21/21 full Windows CI checks; all 24 actual exported campaign stages cleared across four modes, including all 20 real carry transitions. Measured campaign combat totals were Normal 32:13, Expert 31:00, Bullet Hell 34:19 and Expert Bullet Hell 35:46. Maximum paired duration difference 22.1%, longest pre-boss counted-threat quiet interval 5.933 seconds; both within the approved RC-specific bounds.
- **Origin:** all 1,055 shipped media imports match the reviewed original Starfall art/audio and documented project-derived sources, including all 13 new score loops. Godot copyright and license notices are included. The attached receipt binds the ZIP to the reviewed source.

This is a playtest candidate, not final balance sign-off. The frozen 300 ms isolated benchmark recorded Normal 419/432 clears, Bullet Hell 421/432, and Bullet Hell ×2 414/432 (16 defeats, two unfinished). The agreed 50–60% stress defeat target is not met; both human readability and actual play feel need testing. The finite nonbanking L42 Test Lab is a separate comparison, not the cyclic campaign.

Exact source: `ce59c95793b1e68ed25870a6572e30959dd8ca00`.

ZIP SHA-256: `b73f51841bb8866d486579fd8d903c3868c482139110fe54f0a77e290f3dd6aa`.

Verification runs: [native and source](https://github.com/mmilja/project-starfall/actions/runs/52143252783), [full Windows](https://github.com/mmilja/project-starfall/actions/runs/52143252883), [focused](https://github.com/mmilja/project-starfall/actions/runs/52143232883).
