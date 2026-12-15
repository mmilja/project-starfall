# RC2 R31 — conservative repository footprint

The local pre-cleanup repository had a 144 MiB .git directory (138.53 MiB packed history) and roughly 165.57 MB in tracked worktree files, predominantly source asset packs (77.32 MB), design/art documentation (39.65 MB) and concept images (39.33 MB). Game runtime tracked files were about 7.49 MB. No generated Godot/build/cache directory was tracked. This change removes exactly two duplicate PNG files, saving 3,255,514 bytes before small documentation/test overhead. Their canonical byte-identical copies remain at the linked paths, with no runtime path altered. All unique art, PDF studies, archive parts, catalogs and rights/provenance evidence remain. In particular source packs are deliberately kept because the README and existing hardening inventory rely on them.

This does not shrink existing Git history. Do not rewrite history or force-push. To obtain a much smaller new local checkout for Godot source playtesting only (not the full archive-analysis and source-development workflow), use a depth-one partial sparse clone:

```powershell
git clone --depth 1 --filter=blob:none --sparse https://github.com/mmilja/project-starfall.git
cd project-starfall
git sparse-checkout set game tools
```

Open `game/project.godot` in Godot 4.7.2. The private Core source entry is `res://rc/private_core_entry.tscn`, run current scene (F6). Full development/asset provenance requires all paths; use a regular full checkout for that. This is not a request to delete an existing local clone or its work.

The lightweight exact check verifies absent duplicate paths, SHA-256 equality of the retained canonical files and tracked source-pack metadata. Existing full Windows export and gameplay suite remain required. No assets or licensing claims are expanded.
