"""Exact duplicate consolidation guard; no repository history mutation."""
from hashlib import sha256
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parents[1]
canonical = {
    "art/concepts/vanguard-interceptor-lineup.png": "ce11f056c529d1d10b27decc5ebad5a3411e7f4f390187dea57ccf303dbc1dbb",
    "game/art/orbital/backgrounds/orbital_defense.png": "5a8e6ffc71e1344d83b29a489596fdbad582eb9437a3696e1fb6037fcd0ad00b",
}
retired = ["art/concepts/vanguard-wingtip-concepts.png", "art/concepts/earthlike-horizon.png"]
tracked = set(subprocess.check_output(["git", "ls-files", "-z"], cwd=root).decode().split("\0"))
for name, digest in canonical.items():
    assert name in tracked and sha256((root / name).read_bytes()).hexdigest() == digest, name
for name in retired:
    assert name not in tracked and not (root / name).exists(), name
for name in ["assets/packs/README.md", "assets/packs/split-packs.json",
             "assets/packs/reassemble_pack.py", "docs/art/C07-orbital-assets.md",
             "game/art/vanguard/README.md"]:
    assert name in tracked and (root / name).is_file(), name
assert not any("/.godot/" in f or "/__pycache__/" in f for f in tracked)
print("R31 exact duplicate consolidation and retained source provenance failures=0")
