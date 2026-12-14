# C06: Core rank-as-health, current Pulse and Spreader

This isolated Classic Orbital fixture compares existing GF05 weapon profiles.
It changes no firing table, health rule, difficulty, public cap, or route.
Use the C04 fixed loot sample for matched inputs. The fixture starts at T3 with
no lives counter, no shield charges, and the same C02 candidate cap of three.
The fixed tests set rank directly at the start; this is not campaign evidence.

| Weapon | Natural T3 aimed scout kill | Real C04 pickup collected | Fixed T1/T6/T8/T10 half-angle in first 12 ticks |
|---|---:|---|---|
| Pulse Cannon | 57 ticks of held fire | T3 → T4 | 0° / 0° / 0° / 0° |
| Plasma Spreader | 102 ticks of held fire | T3 → T4 | 12° / 24° / 24° / 30° |

Both can kill the aimed Scout even at T1. The Pulse is quicker against this
one target; the Spreader's projectiles cover a wider fan. This one test is
not evidence that the wide pattern wins an actual formation matchup.
T6 and T8 can share a launch-angle sample while still differing over multiple
volleys; the GF05 regression covers tier-specific periodic effects.

Leaving the item uncollected gives no rank. Two spaced hits from T3 leave
critical T1; a clustered hit inside contact grace cannot take another rank;
the next eligible hull hit ends the attempt. Three physically collected
shield stacks at T10 each absorb one real hull contact, starting at zero
charges; the fourth contact lowers rank to T9 without spending a life.
At a T10 → T9 hit, previously launched projectiles retain their T10
payload and speed while new launches use T9.

Automated scripted evidence, not a balance sign-off. The high-buffer case
is a stress test, not a claim that the campaign offers three shields at
T10. Later matched encounter comparisons must check safe recovery windows,
rank distribution, and boss pacing before exposing the rules publicly.
