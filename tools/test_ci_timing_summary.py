import copy
import re
import unittest
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def load_summary():
    source = (ROOT / '.github/workflows/windows-full-playtest.yml').read_text(encoding='utf-8')
    anchor = '      - name: Record own-run numeric CI timing\n'
    assert source.count(anchor) == 1
    block = source.split(anchor, 1)[1]
    assert '        continue-on-error: true\n' in block
    assert 'Authorization' not in block and 'github.token' not in block
    match = re.search(r"(?ms)^          python3 - <<'PY'\n(.*?)^          PY\s*$", block)
    assert match
    script = '\n'.join(line[10:] for line in match.group(1).splitlines())
    ns = {'__name__': 'ci_timing_test'}
    exec(compile(script, 'ci_timing_inline', 'exec'), ns)
    needs = re.search(r'(?m)^    needs: \[(windows-package,.*?)\]$', source)
    assert needs and set(needs.group(1).split(', ')) == ns['WORKERS']
    assert source.index('test "$result" = success || exit 1') < source.index(anchor)
    return ns


class TimingSummaryTest(unittest.TestCase):
    def setUp(self):
        self.ns = load_summary()
        self.head = 'a' * 40
        start = '2026-01-01T00:00:00Z'
        end = '2026-01-01T00:00:10Z'
        self.payload = {'total_count': 24, 'jobs': [
            {'name': n, 'run_id': 42, 'run_attempt': 1, 'head_sha': self.head,
             'status': 'completed', 'conclusion': 'success', 'started_at': start,
             'completed_at': end, 'steps': [
                {'number': 1, 'conclusion': 'success', 'started_at': start, 'completed_at': end}]}
            for n in sorted(self.ns['WORKERS'])]}
        self.payload['jobs'].append({
            'name': self.ns['AGGREGATE'], 'run_id': 42, 'run_attempt': 1,
            'head_sha': self.head, 'status': 'in_progress', 'conclusion': None,
            'started_at': '2026-01-01T00:00:12Z'})

    def report(self, payload):
        return self.ns['summarize'](payload, 42, 1, {self.head})

    def test_exact_numeric_summary(self):
        output = self.report(self.payload)
        self.assertIn('Worker window: 10.000s; aggregate start delay: 2.000s.', output)
        self.assertEqual(sum(l.startswith('| windows-') for l in output.splitlines()), 23)

    def test_reject_incomplete_or_mismatched_metadata(self):
        mutations = [
            lambda p: p.update(total_count=23), lambda p: p['jobs'].pop(),
            lambda p: p['jobs'][0].update(run_id=43), lambda p: p['jobs'][0].update(run_attempt=2),
            lambda p: p['jobs'][0].update(head_sha='b' * 40),
            lambda p: p['jobs'][0].update(name=p['jobs'][1]['name']),
            lambda p: p['jobs'][0].update(conclusion='failure'),
            lambda p: p['jobs'][0].update(completed_at='2025-01-01T00:00:00Z'),
            lambda p: p['jobs'][0]['steps'][0].update(started_at='2025-01-01T00:00:00Z'),
            lambda p: p['jobs'][0]['steps'].append(p['jobs'][0]['steps'][0]),
            lambda p: p['jobs'][-1].update(status='completed'),
            lambda p: p['jobs'][-1].update(started_at='2026-01-01T00:00:01Z')]
        for i, mutation in enumerate(mutations):
            with self.subTest(mutation=i):
                payload = copy.deepcopy(self.payload)
                mutation(payload)
                with self.assertRaises((ValueError,TypeError,KeyError)):
                    self.report(payload)

    def test_no_redirect(self):
        req = urllib.request.Request('https://api.github.com/')
        self.assertIsNone(self.ns['NoRedirect']().redirect_request(
            req, None, 302, '', {}, 'https://external.invalid/'))


if __name__ == '__main__':
    unittest.main()
