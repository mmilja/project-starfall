# CI: independent RC2 integration shards

## Measured bottleneck

The actual #506 full Windows job timings showed the unsplit RC2 integration lane taking 1,039 seconds, longer than the 696-second serial four-mode campaign check and 689-second RC3 Colony lane (the 98-test Core lane was split separately in #515). Within RC2, four independent APPDATA-isolated source entry, rank carry, Hive reinforcement and Hive demonstration steps took approximately 473 seconds together (275 + 12 + 93 + 93). The remaining eight independently provisioned Lab and source steps took approximately 530 seconds together. The original overhead was about 36 seconds.

## Implementation

Retain `windows-rc2-integration` with the original first four proof steps and add mandatory `windows-rc2-lab-sources` with the original last eight proof steps. Both use the same original exact-head checkout, matching Godot installer and source import. Every isolated APPDATA path, command, marker assertion, failure condition and order inside the respective shard is unchanged. No test is removed or downgraded. The complete serial progression/campaign lane stays intact.

The full aggregate now demands success from all 23 Windows lanes, including the new RC2 Lab lane. The original focused selector registry and aggregate validation are updated accordingly. Its existing self-test now also executes the exact label admission/concurrency truth table. There is no custom timeout or new publication path.

Expected critical path, assuming parallel runner availability and unchanged timings: RC2 lanes approximately 509 and 566 seconds each, compared with 1,039 seconds previously. Other previously measured 689/696-second lanes then dominate; speedup of the overall full gate should be measured on the integrated exact head, not promised from this estimate alone.

## Verification

- Compared parsed YAML against the exact preceding label-dispatch tree: three identical setup steps per shard; all 12 original proof steps byte-identical in parsed content and concatenated original order (4 + 8); all other jobs identical except aggregate dependencies and its result guard.
- `python tools/ci_fast_checks.py --self-test` passed; `check_full_conditions` independently confirms all 23 Windows dependencies/results are required. The exact label trigger truth table passes 2,030 comparisons with zero failures for the new full job count.
- Pinned actionlint 1.7.7 and `git diff --check` passed. Actual Windows performance and full mandatory results still require integrated CI.
