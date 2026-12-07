# Hive starter sortie

Run `res://combat/hive_fixture.tscn` directly. Times below are seconds from wave entry. A clear requires every scheduled spawn to enter and every enemy to be destroyed. Wave five emits the ordinary clear signal at index 4 and advances the director to index 5, the internal handoff for F03.

| Wave | Formation and timing | Starter route |
| --- | --- | --- |
| Outer Comb | Three ships at 0. First escort cue at 1.5, shots at 2.5 and 3.5, then 2 seconds of rest. | Fire from center to break the Conductor or hold between escort lanes through both shots. |
| Split Brood | Left pack enters at 0, right at 3. Each takes 0.7 seconds to settle. First cues at 1 and 4, with 0.75 seconds per escort and a 7-second rest per pack. | Sweep between the packs, then collect the weapon tier dropped at (360, 650) on clear. Six ships can be on screen. |
| Feeding Lane | Center Rook and right formation enter at 0. Rook attacks at 1. The first linked cue starts at 1.5, with 0.9 seconds per escort and a 2-second rest. | Clear the center firing lane to the left and turn back for firing angles. |
| Shedding Chamber | First cue at 1, escort shots at 1.8 and 2.6. Needle dive window runs from 2.8 to 4.7. Shield drops at (360, 650) at 5. Next sequence starts at 7.6. | Leave the Needle's left lane and collect the shield in the center during the reset. |
| Queen’s Corridor | Relay protects the Conductor through 3.2. First cue at 1, shots at 1.9 and 2.8. The next cue is at 7.3. Bastion fires down x=360 at 2.7, then every 4 seconds, opening for 2 seconds. | Move from center to x=235 at the first cue, then line up on the exposed Conductor before the next sequence. Blue links identify Relay protection. An amber triangle points to the announced escort. |

The automated starter pilot uses the Shallow flight path, pulse fire, keyboard and mouse. It exercises both opening decisions, collects both pickups and compares all five clear ticks after retry. Human review should check whether a first-time pilot can identify the announced escort and find the exposed Conductor without these notes.
