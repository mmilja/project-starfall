# Final Armada internal fixture

Open `res://combat/final_armada_fixture.tscn` directly in Godot 4.7.2. The third clear sounds the flagship warning. The fixture uses the starter Pulse Cannon and missile burst. Its low-contrast fleet silhouettes are original SVG geometry. The Rooks, Conductor group, Bastion, gravity emitter and combat cues reuse the shipped sector resources.

| Beat | Route and firing opportunity | Keyboard / mouse margin |
| --- | --- | --- |
| Picket Line | From x=72 or 648, reach x=280 while the right arrival reveals. The lead Rook spawns at 0 s and the wing at 1 s. Their side opens for return fire after their pass. | 3.10 / 2.80 s before the marked first attack |
| Relay Wall | From the same entry flanks, cross to x=570 or 155. Let the Conductor announce west then east while the Bastion holds center. After the order, align with the escorts and the open core. Collect the secondary pickup from x=360 after clear. | 1.55 / 1.57 s before the first linked discharge |
| Fleet Gate | From x=218 or 88, leave the rail band (x=40–310) for x=360. Rail active at 3.40–4.40 s. Approach x=504, then leave the first predicted landing for center. Fire on the emitter after the curve passes and leave the second landing lane. | 3.13 / 2.88 s before rail activation, 0.72 s each before first gravity launch |

The west emitter arrives at 3 s. The curved previews begin at 5 and 8 s, with 1.25 s to launch and 1.5 s to landing. The second shot is independent of the emitter. Margins measure the first simulation step ending within six pixels of the stated safe aim.

### Fixed-step evidence

Ticks count from launch at 60 Hz. The test steers into each opening position before advancing the encounter clock. Each route spent one missile at launch and regained one from the Relay Wall clear pickup.

| Event | Keyboard, full effects | Mouse, reduced flash and shake |
| --- | ---: | ---: |
| Lead / wing Rook first seen | 1 / 60 | 1 / 60 |
| Picket clear / four Relay Wall ships first seen | 360 / 361 | 360 / 361 |
| Relay Wall clear and pickup spawn | 921 | 880 |
| Secondary collected | 962 | 921 |
| Gravity emitter first seen | 1101 | 1060 |
| Fleet Gate clear and flagship warning | 1566 | 1525 |

Both routes finished with three lives and reproduced the spawn, pickup and clear ticks on retry. These are automated flights. Human recognition, comfort and authoring or art hours remain unmeasured.
