# R01 — explicit private Core entry and reproducible export

In Godot 4.7.2 open `game/project.godot`, open
`res://rc/private_core_entry.tscn`, and press **F6** (Run Current Scene).
Ordinary F5 retains the historic public entry pending N06. Explicit editor
entry keeps settings in `user://private_core_editor/settings.save` and
campaign in `user://c16-probe/rc2-editor/human-session.save`; the older
profile is not accessed on this entry. The separate private RC export
uses `Project Starfall RC2` data folder, not the public profile.

From the repository on Windows with matching templates installed:

```powershell
python tools/package_private_rc.py --godot "C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --output-dir .\private-builds --verify
```

This packs exact tracked HEAD in a staging project, never changes ordinary
project settings, verifies source entry and the actual extracted private
Windows build through the real first sortie and safe return. No public
RC upload/tag/release. Scope is R01 entry, not the later title/menu redesign.
The candidate is separately identified in title and Build.json; controls
and saves are isolated. Existing private source launcher remains usable.
