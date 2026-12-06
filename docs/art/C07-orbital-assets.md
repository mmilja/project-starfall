# Orbital Defense sortie assets

The runtime files under `game/art/orbital/` are byte-for-byte extracts of the matching paths under `Project_Starfall_Orbital_Defense_Assets/` in `assets/packs/Project_Starfall_Orbital_Defense_Asset_Pack.zip` (v0.1.0). The archive SHA-256 is `2cfca820cb28eedbd75e2013ed56f57adb5de053f9edd766946f7ba5f74880a5`. The existing Needle matches `sprites/ships/needle.png` in the same pack.

The pack README credits the project’s concept sheet and project-generated atlases and backdrop, original vector art, and procedurally synthesized music and sound. Its manifest, integration layouts and source prompts accompany the originals in the archive.

The Vanguard uses the authored 64-unit sprite and local module sockets, with the gameplay muzzle retained. Each wing mark on the Needle shares the sprite’s dive transform. The Warden’s plasma mount and wreck share its existing target bounds. Music loops on the Music bus. The missile launch, player impact and inbound boss cues use Effects. Reduced flash hides the plumes and keeps the damage label. Reduced shake fixes the planet in place.
