"""Assert exact eight-root source and receipt parity for a route."""
import argparse
import json
from pathlib import Path


def rows(path):
    text = path.read_text(encoding="utf-8", errors="replace")
    if "ROOT COMPILE DONE count=8 failures=0" not in text or any(
        line.startswith(("SCRIPT ERROR:", "ERROR:")) and "resources still in use at exit" not in line
        for line in text.splitlines()
    ):
        raise ValueError(f"Incomplete root comparison: {path}")
    values = [json.loads(line[len("ROOT COMPILE "):]) for line in text.splitlines() if line.startswith("ROOT COMPILE {")]
    result = {(row["route"], row["mode"], row["root"]): row for row in values}
    if len(result) != 8 or len(values) != 8:
        raise ValueError(f"Nonunique route proofs: {path}")
    return result


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("baseline", type=Path)
    p.add_argument("candidate", type=Path)
    p.add_argument("route")
    a = p.parse_args()
    before, after = rows(a.baseline), rows(a.candidate)
    if before.keys() != after.keys() or any(key[0] != a.route for key in before):
        raise ValueError("Different bank roots")
    for key in before:
        x,y=before[key],after[key]
        if {k:v for k,v in x.items() if k != "ms"} != {k:v for k,v in y.items() if k != "ms"}:
            raise ValueError(f"Different source or receipt manifest: {key}")
    print(f"RC7 PARENT PARITY {a.route} roots=8 exact=8 baseline_ms={sum(x['ms'] for x in before.values()):.1f} candidate_ms={sum(x['ms'] for x in after.values()):.1f}")


if __name__ == "__main__":
    main()
