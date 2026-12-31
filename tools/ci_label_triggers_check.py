"""Exercise the exact opt-in job and concurrency expressions without runners.

This evaluates the deliberately small GitHub expression subset used here,
not general YAML or arbitrary Python. An unsupported expression fails closed.
"""
from pathlib import Path
import itertools
import re

ROOT = Path(__file__).resolve().parents[1]
INTEGRATED_LABEL = "rc7-integrated-qualification"
INTEGRATED = {
    "windows-full-playtest.yml", "rc7-certified-native-entry.yml",
    "rc7-menu-ui-check.yml", "rc7-reference-cache-check.yml",
    "rc7-parent-layout-check.yml", "rc7-native-lifecycle-benchmark.yml",
}
CONFIG = {
    "rc7-certified-native-entry.yml": ("rc7-certified-native-entry", True, True, "rc7-certified-entry", 1),
    "windows-full-playtest.yml": ("full-checkpoint", True, False, "Windows full playtest", 24),
    "rc7-menu-ui-check.yml": ("rc7-menu-ui-check", False, True, "rc7-menu-ui", 1),
    "rc7-focused-lab-benchmark.yml": ("rc7-focused-lab-pair", True, True, "rc7-focused-lab-pair", 1),
    "rc7-result-navigation-check.yml": ("rc7-result-navigation-check", False, True, "rc7-result-navigation", 1),
    "rc7-certified-worker-benchmark.yml": ("rc7-cert-worker-benchmark", True, True, "rc7-cert-worker-benchmark", 1),
    "rc7-native-lifecycle-benchmark.yml": ("rc7-lifecycle-benchmark", True, True, "rc7-lifecycle", 1),
    "rc7-reference-cache-check.yml": ("rc7-reference-cache-check", False, True, "rc7-reference-cache", 1),
    "rc7-parent-layout-check.yml": ("rc7-parent-layout-check", False, True, "rc7-parent-layout", 1),
    "rc7-normal-core-tail-benchmark.yml": ("rc7-normal-core-tail-benchmark", True, True, "rc7-normal-core-tail", 1),
    "rc7-bullet-package-source-benchmark.yml": ("rc7-bullet-package-source-benchmark", True, True, "rc7-bullet-package-source", 1),
    "rc7-lazy-flagship-art.yml": ("rc7-lazy-flagship-art", False, True, "rc7-lazy-flagship", 1),
    "rc7-expert-early-pair-benchmark.yml": ("rc7-expert-early-pair-benchmark", True, True, "rc7-expert-early-pair", 1),
    "rc7-armada-three-benchmark.yml": ("rc7-armada-three-benchmark", True, True, "rc7-armada-three", 1),
}
TOKEN = re.compile(r"\s*('(?:[^']|'')*'|[a-zA-Z_][\w.*]*|\d+|\|\||&&|==|!=|[(),])")


def evaluate(expression, context):
    tokens = []
    end = 0
    for token in TOKEN.finditer(expression):
        assert token.start() == end, expression[end:token.start()]
        tokens.append(token.group(1))
        end = token.end()
    assert not expression[end:].strip(), expression[end:]
    pos = 0

    def take(value=None):
        nonlocal pos
        assert pos < len(tokens), expression
        token = tokens[pos]
        assert value is None or token == value, (value, token, expression)
        pos += 1
        return token

    def peek(value):
        return pos < len(tokens) and tokens[pos] == value

    def equal(a, b):
        return a.casefold() == b.casefold() if isinstance(a, str) and isinstance(b, str) else a == b

    def atom():
        token = take()
        if token == "(":
            value = parse_or()
            take(")")
            return value
        if token.startswith("'"):
            return token[1:-1].replace("''", "'")
        if token.isdigit():
            return int(token)
        if peek("("):
            take("(")
            args = []
            if not peek(")"):
                args.append(parse_or())
                while peek(","):
                    take(",")
                    args.append(parse_or())
            take(")")
            if token == "contains":
                return any(equal(item, args[1]) for item in (args[0] or []))
            if token == "format":
                return args[0].format(*args[1:])
            if token == "always":
                assert not args
                return True
            raise AssertionError(f"Unsupported function: {token}")
        assert token.startswith("github.") or token == "needs.package.result", token
        return context.get(token)

    def compare():
        value = atom()
        if peek("==") or peek("!="):
            op = take()
            matched = equal(value, atom())
            return matched if op == "==" else not matched
        return value

    def parse_and():
        value = compare()
        while peek("&&"):
            take("&&")
            right = compare()
            value = right if value else value
        return value

    def parse_or():
        value = parse_and()
        while peek("||"):
            take("||")
            right = parse_and()
            value = value if value else right
        return value

    result = parse_or()
    assert pos == len(tokens), (tokens[pos:], expression)
    return result


def unwrap(expression):
    return expression[3:-2].strip() if expression.startswith("${{") else expression


def group_value(group, context):
    return re.sub(r"\$\{\{(.*?)\}\}", lambda m: str(evaluate(m.group(1), context)), group)


def main():
    comparisons = 0
    for filename, (label, manual, same_repo, prefix, count) in CONFIG.items():
        source = (ROOT / ".github/workflows" / filename).read_text()
        job_conditions = re.findall(r"^    if: (.+)$", source, re.M)
        group, = re.findall(r"^  group: (.+)$", source, re.M)
        assert len(job_conditions) == count, (filename, len(job_conditions))
        for action, present, integrated, added, own in itertools.product(
            ["opened", "reopened", "synchronize", "labeled", "workflow_dispatch"],
            [False, True], [False, True], [None, label, INTEGRATED_LABEL, "unrelated-label"], [False, True],
        ):
            dispatch = action == "workflow_dispatch"
            if dispatch and not manual:
                continue  # These workflows have no manual trigger.
            if action == "opened" and filename != "windows-full-playtest.yml":
                continue  # These workflows have no opened trigger.
            labels = [label] if present else []
            if integrated:
                labels.append(INTEGRATED_LABEL)
            if added and added not in {label, INTEGRATED_LABEL}:
                labels.append(added)
            expected = dispatch or (present and (own or not same_repo) and (action != "labeled" or added == label))
            expected = expected or (filename in INTEGRATED and own and integrated and (action != "labeled" or added == INTEGRATED_LABEL))
            context = {
                "github.event_name": "workflow_dispatch" if dispatch else "pull_request",
                "github.event.action": None if dispatch else action,
                "github.event.label.name": added if action == "labeled" else None,
                "github.event.pull_request.labels.*.name": None if dispatch else labels,
                "github.event.pull_request.head.repo.full_name": None if dispatch else ("mmilja/project-starfall" if own else "fork/project-starfall"),
                "github.event.pull_request.number": None if dispatch else 516,
                "github.repository": "mmilja/project-starfall",
                "github.workflow": prefix,
                "github.ref": "refs/heads/integration/rc7-cycle2" if dispatch else "refs/pull/516/merge",
                "github.run_id": 987654,
            }
            for condition in job_conditions:
                actual = bool(evaluate(unwrap(condition), context))
                assert actual == expected, (filename, action, present, added, own, condition, actual)
                comparisons += 1
            key = group_value(group, context)
            expected_key = f"{prefix}-" + (str(context["github.ref"] if dispatch else 516) if expected else "ignored-987654")
            assert key == expected_key, (filename, key, expected_key)
            comparisons += 1
            context["github.run_id"] = 987655
            next_key = group_value(group, context)
            assert (key == next_key) == expected, (filename, "unrelated events must have separate concurrency keys")
            comparisons += 1
        if filename == "windows-full-playtest.yml":
            jobs = re.findall(r"^  (windows-[\w-]+):$", source, re.M)
            needs, = re.findall(r"^    needs: \[(.+)\]$", source, re.M)
            assert set(needs.split(", ")) == set(jobs) - {"windows-full-playtest"}
            assert any("always()" in expr for expr in job_conditions), "aggregate must run after failures"
            comparisons += 2
    fast = (ROOT / ".github/workflows/windows-playtest.yml").read_text()
    assert "    types: [opened, synchronize, reopened, ready_for_review]" in fast
    assert INTEGRATED_LABEL not in fast
    # Audit every label-triggered workflow, not just the registry above. An integrated
    # event must not activate any optional or release job, even when other labels
    # are already attached. The two parallel probe jobs additionally depend on
    # package success; exercise both outcomes.
    for path in sorted((ROOT / ".github/workflows").glob("*.yml")):
        source = path.read_text()
        if not re.search(r"^    types:.*labeled", source, re.M):
            continue
        conditions = re.findall(r"^    if: (.+)$", source, re.M)
        assert conditions, (path.name, "unconditional labeled workflow")
        other_labels = list(set(re.findall(r"github.event.label.name == '([^']+)'", source)) - {INTEGRATED_LABEL})
        for own, package, labels in itertools.product(
            [False, True], ["success", "failure"], [[INTEGRATED_LABEL], [INTEGRATED_LABEL, *other_labels]],
        ):
            context = {
                "github.event_name": "pull_request",
                "github.event.action": "labeled",
                "github.event.label.name": INTEGRATED_LABEL,
                "github.event.pull_request.labels.*.name": labels,
                "github.event.pull_request.head.repo.full_name": "mmilja/project-starfall" if own else "fork/project-starfall",
                "github.repository": "mmilja/project-starfall",
                "needs.package.result": package,
                "github.event.pull_request.number": 516,
                "github.ref": "refs/pull/516/merge",
                "github.run_id": 987654,
                "github.workflow": "Windows full playtest",
            }
            for condition in conditions:
                assert bool(evaluate(unwrap(condition), context)) == (path.name in INTEGRATED and own), (path.name, condition, own, labels)
                comparisons += 1
            groups = re.findall(r"^  group: (.+)$", source, re.M)
            for group in groups:
                expected_active = path.name in INTEGRATED and own
                key = group_value(group, context)
                assert key.endswith("-516" if expected_active else "-ignored-987654"), (path.name, key)
                context["github.run_id"] = 987655
                assert (group_value(group, context) == key) == expected_active, path.name
                comparisons += 2
    print(f"CI LABEL TRIGGERS comparisons={comparisons} failures=0")


if __name__ == "__main__":
    main()
