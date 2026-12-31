import re
import unittest

from verify_rc7_fit_source_inventory import validate

LEGACY = re.compile(r"popup=true input_selected=true .* visible=true accessible=true bounds=true arrangement=true .* profile=true")


def row(mode, method, scale, slot):
    return (f"FIT SOURCE READ {mode} {method} scale={scale} slot={slot} "
            f"popup=true input_selected=true metadata={slot} need=321.0 available=273.0 "
            "visible=true accessible=true bounds=true arrangement=true "
            "actual_rect=[P: (363.0, 250.0), S: (321.0, 44.0)] "
            "viewport=[P: (0.0, 0.0), S: (720.0, 960.0)] profile=true")


def rows(scale):
    return [row(mode, method, scale, slot) for mode in range(4)
            for method in ("keyboard", "controller") for slot in range(2)]


def evidence(items):
    return "\n".join(items + ["FIT SOURCE READ failures=0"])


class Inventory(unittest.TestCase):
    def test_exact_all_scales(self):
        for scale in (100, 125, 150, 175):
            self.assertEqual(validate(evidence(rows(scale)), scale), 16)

    def test_duplicate_substitution_passes_old_count_only(self):
        items = rows(100)
        items[-1] = items[0]
        self.assertEqual(sum(bool(LEGACY.search(x)) for x in items), 16)
        with self.assertRaisesRegex(ValueError, "duplicate"):
            validate(evidence(items), 100)

    def test_wrong_scale_and_selected_metadata(self):
        items = rows(100)
        for replacement in (items[-1].replace("scale=100", "scale=125"),
                            items[-1].replace("metadata=1", "metadata=0")):
            with self.subTest(replacement=replacement), self.assertRaises(ValueError):
                validate(evidence(items[:-1] + [replacement]), 100)

    def test_failure_and_unexpected_rows(self):
        items = rows(100)
        for replacement in (items[-1].replace("accessible=true", "accessible=false"),
                            items[-1].replace("controller", "pointer"),
                            "FIT SOURCE READ malformed"):
            with self.subTest(replacement=replacement), self.assertRaises(ValueError):
                validate(evidence(items[:-1] + [replacement]), 100)

    def test_missing_duplicate_final_and_error(self):
        items = rows(100)
        for value in ("\n".join(items), evidence(items) + "\nFIT SOURCE READ failures=0",
                      evidence(items) + "\nSCRIPT ERROR: bad", evidence(items[:-1])):
            with self.subTest(value=value[-100:]), self.assertRaises(ValueError):
                validate(value, 100)


if __name__ == "__main__":
    unittest.main()
