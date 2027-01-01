# Measured cycle 05 — four-mode critical tail and independent timing witness

## Scope and decision

Base `73d1172ca4f851538d19bbb73a4e47bf7a8ac92c`,
tree `b0708e68208f88a4ad618b0b43317c5d286eede0`, game
`9603c620880fcefcf998a6c32e22f8cbf8f869f4`. No production game or
workflow scheduling change. Keep the four actual strategic modes in their
existing order on one current profile. Retain all original source, bank,
fresh unlock, predecessor and rank assertions. Do not trade them for a split
historical-fixture run. No timing threshold is substituted for gameplay proof.

## Exact hosted observation — PR 601

Merged commit `bfec9b9e388115cdad170b4c90bd240c4a4f6364`; qualified exact
head `4eb044f4e7c648fd6efb7f91edfebbdb8b8083f5`. The seven exact successful
workflows and 43 jobs are in
[PR601-Qualification-Observation.json](../design/evidence/rc7-measurable-c05-ci/PR601-Qualification-Observation.json).
Replaying the existing offline validator produces byte-identically
[PR601-Qualification-Report.json](../design/evidence/rc7-measurable-c05-ci/PR601-Qualification-Report.json).
A second independent connector collection matched **43/43 decoded UTF-8 SHA-256
hashes** (including a normal-core retry after a transient absent log); see
[PR601-Qualification-Log-Recheck.json](../design/evidence/rc7-measurable-c05-ci/PR601-Qualification-Log-Recheck.json).
One preserved native raw log also reproduced the complete Python timestamp
observation (416 timestamp rows). The aggregate report's
`raw_decoded_logs_rechecked=false` refers only to the raw-file directory
option of that CLI run; it is not changed to true without supplying every
separate raw file. The separate recheck records hashes rather than entire
runner logs. Every reported step count maps in this observation; exact
attempt metadata remains unavailable for all 43. Queue and billable-time
metadata are unavailable; start offsets must not be interpreted as queue time.

| Observed runner interval | Seconds |
|---|---:|
| All seven workflows' first to last log timestamp | 1042.498 |
| Six label-triggered workflows' first to last | 1026.539 |
| Full Windows workers' first to last | 1018.851 |
| Full Windows summed worker seconds (23 workers) | 8408.312 |
| Mapped checkout + editor install + import | 655.535 (7.80% of worker sum) |
| Full campaign worker start offset from full workers' first | 332.686 |
| Full campaign worker observed execution | 686.165 |
| S19c test step interval (includes nonflight work) | 653.508 |
| Aggregate after last worker / execution | 5.175 / 1.481 |
| Native certified entry observed execution | 806.943 |

The independent native certification at that exact #601 head generated 48
actual roots / 1,769,608 bytes in 298.11 s (two workers), versus #600's
425.09 s in a separate hosted run. This is an observed difference, not
matched causal attribution. The critical tail in #601 is instead
`windows-full-campaign` ([job](https://github.com/mmilja/project-starfall/actions/runs/53067401372/job/164326652603)).
Observed concurrency and step sums do not establish runner capacity.

## Actual S19c timing partition

[Authentic proof markers](../design/evidence/rc7-measurable-c05-ci/S19c-601-markers.txt)
and [numeric timing](../design/evidence/rc7-measurable-c05-ci/S19c-601-Timing.json)
were selected from that actual job; the original row/label and summary
markers validate as one ordered proof (`proof_sha256` =
`39029a20d44243bfbec5cad9e5508412602e9d499c4257ac5013e1bc3ddb6d86`).
24 actual positive clears, 20 contiguous rank links, 1,149 actual sourced
bolts / six kinds, max mode delta .124, worst quiet 3.717 s. No new hosted
flight was run for this cycle.

| Campaign wall phase | Seconds |
|---|---:|
| Whole campaign | 645.735 |
| Launch | 252.588 |
| Retry | 176.715 |
| Preflight verification | 45.302 |
| Actual flight + banking | 169.490 |
| Postflight / other | 1.021 / .620 |

Launch + retry + preflight is 73.50% of observed campaign time. Expert
Bullet Hell alone took 276.822 s (launch 104.437, retry 87.064).
S19c intentionally executes Normal → Expert → Expert Bullet Hell → Bullet
Hell in this sequence: actual cold profile equality and independently
locked/unlocked modes establish that Expert Bullet Hell does not require
finishing Normal Bullet Hell first. Every real launch and Retry exercises
source preparation and bank authority; moving modes to parallel
predecessor archives would lose those current-run relationships. Do not
skip launch, retry, independent verification, source authority or banking.
No source-only or proof-only shortcut is accepted.

## Small measured component; no optimization promotion

Localized repeat work is visible in the synchronous expert-prefix block in
`rc2_dynamic_library.gd`: original and revised wave signatures are first
computed for comparison, then recomputed for the receipt only if changed.
An optional diagnostic replayed the exact same comparison and a local
variable reuse alternative on 12 independently compiled Expert / Expert
Bullet Hell roots (six routes per mode), with existing dynamic source
verification and receipt identities. Pressure revision zero is the
historical authored editor path used by the S19c source test; the probe
uses a matching exported RC7 fallback pack for script/assets and explicitly
evaluates the generic reference facts, not exported schema acceleration.

Matching pinned Godot 4.7.2, exact base fallback PCK SHA-256
`7e44f38f7b2a6736ffe07ad35034faea85d71543011542af19198096b12b69cb`,
isolated profile, actual entry and distinct Retry previously passed during
packaging. 66 paired source waves, 22 changed, 12 repetitions per arm;
792 output rows/arm byte-identical by SHA-256, 12 independent source
compiles/verification and original tuned receipt parity. See
[Prefix-Signature-Replay.json](../design/evidence/rc7-measurable-c05-ci/Prefix-Signature-Replay.json).
ABBA original .880990 / .941667 s versus reuse .665960 / .645229 s (24.4%
and 31.5% isolated reductions). Absolute saved time per complete set of 12
authored root scopes is only 17.9–24.7 ms; no whole-run causal acceleration
established. Do not modify the production source for this small effect.
This is not a matched actual Windows or complete campaign speed claim.

## Independent witness hardening

The mandatory timing report previously matched the authentic per-row
receipts and required final markers to have valid shapes, but did not
itself reconstruct the script's original pacing acceptance. Six
self-consistent mutations of the real #601 markers were accepted by the
old validator and rejected by the new one: forged paired-duration
aggregate, forged quiet aggregate, mismatched paired final markers,
quiet above original bound, non-increasing dense-mode Q/second, and
paired-duration delta above original bound. These are aggregate-replay
gaps, not evidence that the actual S19c script failed its runtime assertions.

The timing validator now independently reconstructs the original
matched-pair Q/second comparisons (Normal/Bullet, Expert/Expert Bullet),
the actual max relative duration difference and worst quiet, enforcing
the existing S19c script's .15 and 4.0 s acceptance conditions (this
does not change the separate L42 pacing policy). Both printed aggregates
must agree with the reconstructed original sampled values at the original
three-decimal display precision, and with each other. Negative quiet
is rejected. The genuine archived #601 report remains byte-identical.
[Six actual-receipt controls](../design/evidence/rc7-measurable-c05-ci/S19c-Actual-Receipt-Controls.json)
were executed against both the preceding and hardened validator. Existing
synthetic proof expectations were updated to actually obey the original
gameplay acceptance conditions, without removing any prior rejection.
The existing required Python checks now execute all these tests against
the archived exact marker witness.

## Reproduction and limits

From the exact source:
```sh
python tools/ci_qualification_timing_report.py docs/design/evidence/rc7-measurable-c05-ci/PR601-Qualification-Observation.json \
  --expected-head 4eb044f4e7c648fd6efb7f91edfebbdb8b8083f5 \
  --expected-merge bfec9b9e388115cdad170b4c90bd240c4a4f6364 --expected-pr 601
python tools/s19c_timing_report.py docs/design/evidence/rc7-measurable-c05-ci/S19c-601-markers.txt
python -m unittest discover -s tools -p test_s19c_timing_report.py
python -m unittest discover -s tools -p test_ci_qualification_timing_report.py
python tools/ci_fast_checks.py --self-test
```

The optional prefix probe can run against the exact matching fallback PCK
with an isolated home/data/config/cache and `STARFALL_MEASURED_PREFIX=exact-c05`.
Use the pinned Godot 4.7.2 headless executable and
`--main-pack <exact-pack> --script <absolute tools/rc7_measured_c05_prefix_signature_probe.gd>`.
It is diagnostic only; not a new smoke or replacement for any mandatory
test. No workflow, certified policy, worker count, gameplay data, or
release changed. The required full hosted Windows qualification for
the cumulative candidate is still pending.
