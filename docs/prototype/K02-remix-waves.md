# K02 internal remix flights

Launch through LaunchContext.launch_remix after banking the corresponding original sector. The public selector stays on its existing route list through K02. The two cargo spawns drop in-run primary and secondary pickups respectively. Their durable sidegrade fittings belong to K03.

| Wave | Required survivor, pickup and release |
| --- | --- |
| Convoy Screen | Defeat the plate Guard and its Rook. The Rook starts firing at 2.8 s. Clearing drops a shield. |
| Signal Intercept | The marked intercept_courier reaches (493, 600) at 6.2 s and holds until destroyed. Its defeat drops primary cargo. Interception before the signal clears the pending pair immediately. After the signal, defeat the carrier and defeat or outlast both escorts. |
| Defense Relay | Defeat defense_relay_guard and relay_broadside. Intercept defense_relay_courier or allow its signal and exit. If called, both escorts must resolve. The Broadside enters at 3.6 s and its first volley is due at 6.1 s. Clear drops a secondary pickup before Iron Warden. |
| Running Orders | Stop running_orders_courier to cancel both spawns, or let it leave and resolve the called pair. Clear drops a shield. |
| Split Escort | The marked split_guard holds (360, 485) until defeated and drops secondary cargo. The separate split_escort_courier can be stopped or allowed to call and exit. A completed call adds the two escorts to the clear conditions. |
| Command Screen | Defeat command_screen_guard. Stop command_screen_courier or resolve the Courier and its warned pair. The curve preview starts at 6.4 s, launches at 7.65 s and finishes at 9.15 s. Its completion and the surviving enemies govern release. Clear drops a secondary pickup before Command Bastion. |

Couriers enter at 1 s and signal at 4 s. Each wave's port and starboard escort IDs use its wave ID followed by `_port` and `_starboard`. Markers appear at 5.4 and 6 s. Each ship starts revealing after one second, can fire after three seconds, and exits after four seconds if still alive. The slot carriers have non-exiting routes.

## Matched starter evidence for L

The K02 smoke runs three flights per route per input. Trials 0 and 2 take the same route through wave two. In wave three, trial 0 prioritizes the Courier. Trial 2 takes the Guard recovery and handles the called escorts. Trial 1 also allows every earlier call. Times below are wave-relative at 60 Hz in Godot 4.7.2.

| Wave and matched entry | Courier first | Guard opening first |
| --- | --- | --- |
| Defense Relay, keyboard (580.47, 830.25), mouse (576, 831.60), tier 1, three lives | Cancel the pair. The Broadside is the last target at 4.68 s. The wave releases on that hit. | The recovery shot leaves 5/6 HP. Move right to x=449.32/450 at 2 s. The second recovery is reachable. The last starboard escort exits at 10 s and releases the wave. |
| Command Screen, both inputs (360, 864), tier 1, three lives | Cancel the pair. The last enemy resolves at 4.60 s. The remaining 4.55 s consists of 1.80 s until the curve warning, its 1.25 s preview and its 1.50 s flight. | Fire once into opening index 0 of command_screen_guard. The same spawn serial takes damage in opening index 1. Both inputs reach x=449.32/450 at 2 s and return for the second recovery. The starboard escort exits at 10 s, 0.85 s after the curve finishes. |

Both choices retain all three lives in the mixed wave. The pending call draws a dashed line and signal ring. The Guard's plate segment gives way to a full ring during recovery. The staggered flank markers indicate the called pair's entry sides. The escort routes exit automatically, including when the pilot stays out of their firing lanes.

L references are `defense_relay_courier`, `command_screen_courier` and `command_screen_guard`. The Guard's first recovery runs from 1.50 to 2.40 s and its second from 3.90 to 4.80 s. Both routes hand off to their original terminal scenes and bank under separate remix IDs.
