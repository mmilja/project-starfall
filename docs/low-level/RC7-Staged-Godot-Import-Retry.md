# Narrow Windows editor import retry

## Evidence and restriction

The temporary Godot 4.7.2 editor import has intermittently died with Windows access violation `3221225477` (`0xC0000005`) before any actual qualification assertion. For example, extended checkpoint [52560874164](https://github.com/mmilja/project-starfall/actions/runs/52560874164) failed in the separate private source package import and passed all 21 required checks after rerunning only failed jobs. The later native lifecycle expert shard [162657423203](https://github.com/mmilja/project-starfall/actions/runs/52569458621/job/162657423203) also died following a temporary candidate import, with the old wrapper omitting its exit code. This is not a reason to ignore import or gameplay errors.

## Implementation

Retry only an editor import in the disposable package staging directory on Windows, only on the exact access-violation exception code, once. Clear only its generated `.godot` cache before running the identical import command again. Preserve the failed import's log and exact exit code, never touch the original checkout or profile, and propagate any different failure or a second failure. Reject a symlink/non-directory staged cache and non-disposable paths. All normal package export, actual entry and release qualification checks still run unchanged. There is no additional verification timeout, skipped assertion or acceptable failed import.

Six unit cases cover signed and unsigned AV status, successful import unchanged, ordinary errors and non-Windows no retry, second failure propagation, unsafe stage rejection, non-directory cache preservation and first/second log evidence. The focused gate runs these tests. Actual Windows native verification and package checks still required before shipping.
