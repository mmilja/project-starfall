# RC7 Bullet Expert worker timing experiment

Status: optional offline tool prepared. No new workflow or required
scheduling change, no hosted run launched.

The completed cycle 05 full Windows checkpoint (52997757726) retained
all 24 jobs and had 741.315s first worker log to aggregate completion.
The second-last Bullet Expert worker (164096002984) began +382.693s
and executed 325.427s. Its original step start intervals were:

| Original source check | Seconds |
| --- | ---: |
| R35 actual six matched Expert Bullet sectors/pressure | 178.721 |
| S11b actual Colony command return branches | 52.140 |
| S19b current strategic Lab representative mode 1 | 63.614 |

Each test has its original separate profile and no other process's
completed save as a prerequisite. The proposed two lanes run the
unchanged R35 original command independently while S11b and S19b
run their original commands in order with separate private profiles.
The S19b command retains the exact trailing
`res://rc/private_core_entry.tscn -- --strategy-matrix-mode=1`
and both original success markers. No source/pressure/cold/profile
assertion is replaced. Original test execution was about 179s versus
116s in the two would-be lanes, but actual concurrent contention may
erase that opportunity.

Genuine C4 and C5 native console preflight (worker IDs 164085199203
and 164096002984, removing only GitHub timestamp prefixes and CRLF
normalization) passed the optional validator and matched all three
complete normalized output sequences:

- R35 `891b76b3210be6073245213612ddea8de805bf56426a2f2cd8d2fd576f411d65`
- S11b `bbb7ab012c6e9f2b310ae47e803a28c0a1d65d523d73dd7311d7d2ebf4bca8a5`
- S19b `df6c072c8db133970433b6da2e8e52c5e31462b2ede515d6cfc8d79aa54cd13c`

The strict comparison retains all 12 original full logs over two
counterbalanced serial/concurrent trials, checks original errors,
exits, all markers, 42 actual flight rows each arm (39 complete
clears and three deliberately bounded partial source witnesses),
actual matched-pressure and entry row counts, paid source
settlement, and full raw SHA equality across arms. The original
GDScript proof is the authority for all detailed assertions.

Do not launch extra hosted experiments during mandatory backlog.
Only consider promotion after both controlled native comparisons
pass full original proof parity and show at least 10% lower worker
execution. No required check, job or original command was changed.
No whole-checkpoint speed claim from uncontrolled cross-run data.
