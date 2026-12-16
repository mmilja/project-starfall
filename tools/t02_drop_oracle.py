"""Independent integer reference for the 1–30 adaptive probability grid.

Python's integers are unbounded. Recalculate the golden digest checked by
the Godot gate without repeating its overflow-saturation implementation.
"""
from pathlib import Path
from hashlib import sha256
import json
import re
source = (Path(__file__).resolve().parents[1] / "game/combat/adaptive_recovery.gd").read_text()
fraction_factors = json.loads(re.search(r"const FRACTION_FACTORS := (\[[^\n]+\])", source).group(1))
surplus_floors = [60, 35, 20, 10, 5, 3, 2, 1]
values = []
for cap in [10, 15, 20, 30]:
    for expected in [100, 101, 300, 599, 600, 799, 800, 1000, 1100, 1500, 1999, 2000, 2500, 2999, 3000]:
        if expected > cap * 100:
            continue
        for rank in range(1, cap + 1):
            for base in [100, 2500, 8500]:
                if rank == cap:
                    values.append("0")
                    continue
                deficit = expected - rank * 100
                whole, remainder = divmod(deficit, 100)
                numerator = base * fraction_factors[remainder]
                denominator = 1_000_000
                if whole >= 0:
                    numerator *= 3 ** whole
                    denominator *= 2 ** whole
                else:
                    numerator *= 2 ** -whole
                    denominator *= 3 ** -whole
                floor = 100
                if cap > 15 and deficit < -500:
                    floor = surplus_floors[min((-deficit - 500 + 99) // 100, len(surplus_floors)) - 1]
                values.append(str(max(floor, min(8500, (numerator + denominator // 2) // denominator))))
print(len(values), sha256(",".join(values).encode()).hexdigest())
