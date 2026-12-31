# GitHub narrow-diff review: apparent false positives

## Summary

The GitHub integration for an OpenAI Dot has successfully created and merged many scoped, verified changes in this public repository, but its independent review has rejected two narrow, owner-approved changes when uploading the complete source file. The reason given does not match the actual difference from the accepted predecessor. The goal of this report is to request investigation and a supported resolution, not to change repository protections, disable review or bypass a safety decision.

Repository: [mmilja/project-starfall](https://github.com/mmilja/project-starfall).

## Observed behavior

1. An existing repository file contains substantial previously accepted code. A narrow, evidence-led correction changes only a small section of that file.
2. The repository owner explicitly authorizes that exact correction. Its scope is independently checked and regression tests are run locally.
3. The GitHub integration receives the complete revised file content for object creation. The independent automated review rejects the operation before the integration actually writes the object to GitHub.
4. The rejection describes apparently unrelated implementation content or modified numeric constants, despite the surrounding file bytes being unchanged. No corresponding GitHub HTTP/ruleset or branch-protection denial is observed.
5. The same operation remains rejected even after the owner specifically authorizes the narrow change and the exact inverse-byte comparison is repeated.

This is consistent with an apparent whole-file-versus-diff classification false positive; the underlying implementation of the reviewer is not assumed to be known.

## Evidence

- December 30, 2026: a narrowly scoped visual indicator correction was authorized and rejected at upload. It targeted existing display feedback only. No production change was published; exact graphical qualification remains necessary.
- December 31, 2026: a separate input/state-lifecycle defect was reproduced after an operation had already completed and been durably saved. An ineligible restart incorrectly mutated internal state in three actual test cases. The candidate contains three added lines, two comments and one conditional return, with zero deleted lines. An exact reversal established that every other byte was identical to the accepted predecessor. All three previously failing cases passed locally, existing normal entry/retry was verified, and saved data and receipts were unchanged. The review still rejected object creation, including a retry after explicit owner approval.
- Other independently scoped presentation, testing, and documentation updates continued and were accepted through the same connected GitHub integration. This is not a general lack of repository write access.

The [blocked-fix register](Starfall-Blocked-Fix-Register.md) records both cases, their current status, qualification criteria, and existing evidence. The detailed second-case reproduction and outcomes are recorded in [the immutable cycle 21 evidence](https://github.com/mmilja/project-starfall/blob/6f3d8b1c23b547293b0bb71d1fe9f21fb6ddb224/docs/low-level/RC7-Integrated-Cycle-21-Evidence.md).

## Expected behavior and requested resolution

Please investigate whether independent review can distinguish an owner-authorized and verified narrow revision from the unchanged, previously accepted surrounding file content. If reconsideration is supported for this class of Dot integration action, please advise the user how to request it. All existing safety decisions, branch protections, mandatory checks and source evidence remain in place; no rejected upload has been redirected through another tool.
