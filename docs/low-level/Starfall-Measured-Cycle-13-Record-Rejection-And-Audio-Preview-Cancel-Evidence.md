# Measured cycle 13: rejected record feedback and interrupted audio preview

## Exact scope

Cumulative baseline `968e0434d7f7119382a25b935c6224fcd18ac724`, tree `836e01f9cdc7eb394ad8792d4437ee04d0c8c3ac`, game `6b8a0050a444ef72ce1ba5ff594ef84d48f50d89`. The previously exported exact same game tree PCK from C11 initial `c3709eea1628b20a6716d098387b2dd7263cb8fa` was reused for baseline (`379df37249d7b327ed4c0487509419fce77f7cf5973bd5f08a4ebdecc0554c2a` SHA-256). Game bytes match; the cumulative C12 additions were tools and documentation. Candidate pack built at `8c91afaf76d2064f29c4df3e87482cdf77d3389f`, tree `5e2c3119312ccbf4da113c7b5507c483b1c3fe7b`, game `7a404202fb776cbf29a44b0f836b8a6e694e3333`, SHA-256 `7580588c6faea1dfdcf302fd460f7f5d1f6a12e635f3101c3d73ffd08d079813`. Matching official Linux Godot 4.7.2 ed1daf0bf; actual isolated exported Entry and Retry pass. No native Windows qualification.

## Reproduced presentation defect

The finite cyclic bank uses one of two certified roots per route and mode. The same validated historical profile from C12 already has the alternate root in each alternate campaign. A real admitted standalone Orbital run can select it on a pre-completion retry, genuinely clear the route and then have the authentic result rejected by the existing record validator. This is not a storage failure: exact valid path and unchanged earlier profile bytes were retained, and two native keyboard/controller Retry Save attempts reproduced rejection. The record's original source and frozen receipt remained intact. The UI showed exactly the same generic `Save pending · Retry Save` as a temporary storage failure, with tooltip `Save this result without repeating the sortie.` and no accessibility description of the rejection. No authority change is justified by this presentation finding.

The two scoped additions (five lines each in Expert and Full Bullet journey `retry_save`) use only the already returned `ERR_INVALID_DATA`, in current cyclic UI and when not saved, after the existing result action presentation. They explain `Result not saved · Record validation rejected this result.` and provide matching truthful tooltip/accessibility description: `Retry validation and save. This result has not been saved.` No admission, receipt identity, finite source bank, validation, accepted result, persistence path, action availability, focus/confirmation, progression, existing tests or release policy changes. Original retry remains available; this does not solve finite-source exhaustion, which belongs to a separately approved source/record design.

| Actual standalone input | Scale | Same genuine simulated source | Baseline evidence | Candidate checks/failures |
|---|---:|---|---|---:|
| Expert | 175% | 203.467 s, 2,283 Q settled | Generic pending + no rejection description | 37/0 |
| Bullet Hell | 125% | 229.333 s, 2,708 Q settled | Generic pending + no rejection description | 37/0 |
| Expert Bullet Hell | 150% | 242.083 s, 3,209 Q settled | Generic pending + no rejection description | 37/0 |

Baseline had 105/0 source/persistence assertions and three actual missing-reason observations. Candidate added two checks per case: original journey authorization plus rejection by the unchanged profile validator on an isolated candidate copy, and exact corrected feedback. All three raw actual combat result rows are byte-identical across baseline and candidate. The existing C12 positive temporary storage failure/retry probe remains the control: a valid fresh receipt still banks exactly once on native Retry Save, followed by actual standalone route selection and handoff, Expert 56/0, BH 49/0, EBH 49/0 (154/0 total). All positive logs byte-identical to C12. No forced saves or fabricated receipts. The unchanged full exported campaign UI passed 7,936/0. Candidate total 411 dedicated assertions and 7,936 unchanged checks. Strict successful logs clean.

## Independent physical audio preview cancellation

At four actual viewport/scale pairs (540×720/100%, 1280×720/125%, 1024×768/150%, 1920×1080/175%), physical left-pointer hold and movement adjust the real Effects slider in title Settings and in paused real AIM practice. While still held, native Esc or controller B exits Settings. Linked Warning Signals correctly tracks preview; independent Warning remains unchanged. The real slider is retired, buses and persisted bytes restore, the subsequent late physical release cannot commit the discarded preview, Settings opener focus is restored; reopening has the exact committed values. Practice state/clock/proof and profile are unchanged on resume, return and skip. This is distinct from direct-signal drag probes and previous warning-sample tests. Baseline and candidate each 146/0, exact identical logs, no production correction justified here.

## Optional reproducibility and raw evidence

Use an isolated XDG data/config/cache directory per process, `--headless --fixed-fps 60 --main-pack <pack> --script <absolute script>`. For `tools/rc7_actual_historical_root_feedback_probe.gd` and existing `tools/rc7_actual_alt_replay_bank_probe.gd`, provide `PERF_FIXTURE` as the validated original historical fixture (SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`) and `-- --mode=expert`, `bullet_campaign` or `expert_bullet_campaign`. The new historical-root probe expects corrected candidate presentation, not the baseline generic pending copy. `tools/rc7_actual_settings_drag_cancel_probe.gd` needs no historical fixture, runs all four scales with real native navigation, and inherits the earlier practice summary label.

SHA-256:
- Baseline collision Expert `b1af95525b8414d3482d1769283b57df824c466051c535734fec6023714794ba`; BH `810ae2cd0184c908634e1529bc9f4ae1d9076c8e92ecea0d71e3c39ff0c5f0d7`; EBH `f8cac3967acc2d7ea968798086bb0653dd2985c097f197f385cfc4864ab8af0f`.
- Candidate collision Expert `e3bc98d5ab42c14ef3b2215bae8b1559491716769098d71cefc0383d26e54d42`; BH `01744a383d4e27b11e10f45c46972d9bb05b4f79533496b27b43707e36bbc73a`; EBH `7d0e6e7efe4fb11a7ef47ab6293223b396c8d593475e5c35cc3a886884c3817f`.
- Baseline and candidate physical Audio cancellation `be090fcdb7fd49c765022826e99b08578fad4df288d672a2463aa4a14384de28`.
- Candidate positive Expert bank/replay `3bf6dfda2eaf0215692c264876cecd2c63c1bc36c546013e80840a55934b2fac`.

- Candidate positive BH bank/replay `61965140d39d085a7cac4aab863dfcfc9932e64271dbafe9bef2335efaeca476`.

- Candidate positive EBH bank/replay `5f1d1700de1ba7c90b754a4168108f2887c1aefeccb7da7c65c62140258a9b60`.

- Unchanged full campaign UI `a61037ff0c9fd07865d334378419628d40b9fc05a896cb01e54642ab2408bb61`.

No previously denied completed Restart or tracking-indicator corrections were attempted. The pre-completion diagnostic retry is the existing reference source setup, not an ineligible completed restart.
