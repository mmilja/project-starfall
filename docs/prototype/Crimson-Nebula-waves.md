# Crimson Nebula fixture

Run `res://combat/crimson_nebula_fixture.tscn` with starter fittings. Coordinates below are logical pixels. The escape point for each warning is the center of the shallow flight path at (360, 864). The two extremes at x=72 and x=648 are equally far along that path. The fixture checks both for each of the seven markers and both steering devices. Each exit marks for one second before emergence, reaches full visibility at two seconds and enables contact or fire at 3.5 seconds.

| Wave | Overlap and route | Clear and supply |
| --- | --- | --- |
| Red Inlet | The left Needle and its wing dive near the left flank. Move to center, then align on their upper holding positions. | Destroy both. Weapon at (360, 460). |
| Split Signal | Right Rooks fire down their own lanes and leave by 6 s. Left Needles stage at 8 s. Center is clear between formations. | Destroy or outlast Rooks and destroy both scouts. |
| Escort Blind | Right Relay is fully targetable at 2 s. Its escort receives protection from 5 to 9 s if both remain. Center is outside the held Rook lane at x=418. | Destroy both. Shield at (360, 460). |
| Crosswind | Left Wraith marks at 2 s and becomes eligible at 5.5 s. It passes above the center ship, then exits at 8.5 s. Right Rook marks at 9 s. | Destroy or outlast Wraith and destroy Rook. |
| Beacon Approach | Right scout dives on the flank and leaves by 6 s. Collect the center missile at (360, 460), then move off the Bastion lane at x=398 between openings. | Destroy or outlast scout and destroy Bastion during a core opening. Wave index reaches five and emits the existing clear signal. |

The fixed-step fixture prints cumulative clear ticks and compares them after retry. Its delayed Crosswind response begins 1.5 s after the warning and reaches center in 0.567 s, leaving 1.433 s before contact eligibility. Render checks sample each exit, a live bolt and a falling pickup at gameplay scale in both effects modes.
