# Historical prototype and implementation records

This directory preserves original phase plans, implementation receipts, evidence checklists and candidate run sheets. Many describe earlier rules that are now retired.

For current gameplay, read [current decisions](../design/CURRENT.md) and [RC7 six-sector design](../design/RC7-Combat-Vertical-Slice-Design.md). For executable downloads and qualification, read [Windows candidates](../Windows-Candidates.md); the older run-sheet paths are not instructions for launching today's build.

Still useful operational references:

- [Five-PR CI checkpoint policy](CI-Five-PR-Checkpoint-Policy.md) describes the fast/full schedule. The full suite has grown from the original 15 jobs to 21 jobs, and the actual [workflow](../../.github/workflows/windows-full-playtest.yml) defines its current checks. No full coverage is removed for speed.
- [Contribution guide](../../CONTRIBUTING.md): current smoke commands and evidence rules.

The original C-, E-, K-, N-, Q-, R-, S-, T-, V- and other phase records document their respective source and decisions. Retain them and link them when investigating an earlier behavior or regression, but do not interpret a historical feature checklist as present-day scope. If an old run sheet conflicts with the latest explicit owner decision or actual code, record that conflict in the current index, not by changing historical measurements.
