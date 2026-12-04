"""Reassemble and verify a split Project Starfall asset pack."""

from argparse import ArgumentParser
from hashlib import sha256
import json
from pathlib import Path


def main():
    root = Path(__file__).resolve().parent
    manifest = json.loads((root / "split-packs.json").read_text(encoding="utf-8"))
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("pack", choices=manifest)
    parser.add_argument("--output-dir", type=Path, default=Path.cwd())
    args = parser.parse_args()
    selected = manifest[args.pack]

    parts = []
    archive_hash = sha256()
    for part in selected["parts"]:
        data = (root / part["path"]).read_bytes()
        if sha256(data).hexdigest() != part["sha256"]:
            parser.exit(1, f"Checksum mismatch for {part['path']}\n")
        archive_hash.update(data)
        parts.append(data)
    if sum(map(len, parts)) != selected["size"] or archive_hash.hexdigest() != selected["sha256"]:
        parser.exit(1, "Archive checksum or size mismatch\n")
    target = args.output_dir / args.pack
    created = False
    try:
        with target.open("xb") as output:
            created = True
            for data in parts:
                output.write(data)
    except OSError as error:
        if created:
            target.unlink()
        parser.exit(1, f"{error}\n")
    print(target)


if __name__ == "__main__":
    main()
