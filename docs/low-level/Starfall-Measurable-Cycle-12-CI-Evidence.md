# Measurable cycle 12 — exact packed directory and storage identities

Status: locally verified preparation against exact C11 cumulative
`c3709eea1628b20a6716d098387b2dd7263cb8fa` (tree
`adf84c1c455e64e19b64ce77ab686fb1fe460d48`, game
`6b8a0050a444ef72ce1ba5ff594ef84d48f50d89`). No changes to gameplay,
source generator, package audio fixture, job topology or verification
assertion counts. Full exact native qualification still required.

## Actual verification gap

The shared exact PCK inventory parser used each raw directory name and
checked MD5/SHA-256 of every entry. It did not reject noncanonical path
spellings (which can denote the same logical file) or storage-range
overlaps (where distinct logical payloads are not independent). Its
header-base condition also permitted a base inside the fixed header.
Hash verification alone cannot establish one distinct canonical file
identity per directory record.

Require exact relative canonical POSIX path names, no backslash/drive
syntax or embedded control characters, valid fixed header/directory
bounds, and disjoint nonempty storage ranges. The checks still allow
ordinary alignment padding and empty payloads, and keep every prior
payload digest, directory count, flags and bounds assertion. No game
pack is altered by verification. No malformed test pack is executed.

## Actual source identities and evidence

The [cycle 12 receipt](../design/evidence/rc7-measurable-c12-ci/Actual-Pack-Inventory-Controls.json)
records two independently parsed, exact matching-editor exports.

| Actual export | Current C11 fallback | Historical C8 certified |
| --- | --- | --- |
| Source commit | `c3709eea1628b20a6716d098387b2dd7263cb8fa` | `e0b41b96dec5a3dd3d2249fe0d27726391af288e` |
| PCK SHA-256 | `440287e3250f04e27936d1df5a283c1a194def23e2b316703a7c46ba9fb7e810` | `07f2a16ec92b76b21bea233d94eff41174f80577aeb14ccdaa94d8f25e938669` |
| Directory entries | 2,842 | 2,891 |
| Nonempty range overlaps | 0 | 0 |
| Maximum inter-payload padding | 15 bytes | 15 bytes |
| Payload/metadata parity (old/new) | exact | exact |

The historical actual certified pack retains its original source identity.
All 48 committed-bank roots, 49 certificate payloads, full index and actual
historical proof fields independently validate; its intentional eight-root
damaged fallback copy is byte-identical to prior mutation output and both
parsers agree on every payload. This is local pack/receipt proof, not a
fresh Windows native entry test or a current C11 certificate.

Eleven detached controls modify actual historical certified directory
records (not source/gameplay): eight noncanonical names, full and partial
nonempty range aliasing with recomputed MD5, and a header-overlapping base
with compensated offsets. The exact old C11-parent parser is mechanically
loaded for comparison; all 11 malformed directories were accepted before,
and all 11 are rejected now. The valid pack bytes are never rewritten.

## Measured cost, not a speed improvement

Three counterbalanced ABBA/BAAB/ABBA local parser groups were run on
each actual in-memory PCK, with full output parity per call. Medians
(previous to candidate): historical certified 108.360 to 126.988 ms;
current fallback 102.578 to 117.219 ms. That is roughly 15–19 ms added
for this proof correction in these samples. This is not a native CI
wall-clock estimate; other local work varied. No throughput benefit is
claimed or speculative scheduling/worker reuse promoted. The native
critical path remains dominated by actual certificate source verification
and runner variability, not this small directory parse.

## Reproduce

Run only with the original authorized exact local packs and their
adjacent original Build.json manifests; do not download or publish
playable binaries as evidence. The optional replay needs the exact C11
parent commit in local Git history to extract the old parser.

```sh
python tools/rc7_measured_c12_pack_inventory_replay.py --current /path/to/c11/ProjectStarfall.pck --certified /path/to/c8/ProjectStarfall.pck
python -m unittest discover -s tools -p 'test_hardening_pck_inventory.py'
python -m unittest discover -s tools -p 'test_rc7_cert*.py'
python tools/ci_fast_checks.py --self-test
```

Actual replay passed all 5,733 original directory entries, 48 roots,
49 certificate payloads, all eight intentional fallback roots and
11 detached controls. Four focused parser units, 21 certificate
units, 9,538 selector comparisons and 11 positive/5 negative exact
certificate-risk controls passed. Exact full-native risk remains
mandatory; no hosted work or new release initiated here.
