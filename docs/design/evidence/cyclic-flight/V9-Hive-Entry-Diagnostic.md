# Hive entry pilot sensitivity (V9)
Frozen source 88a868e18fd22a53807346025f04858ea6fa0343, game tree d603a0e65cd82a32db172c6b3661321ed42fdd5b. This is diagnostic only; never amend the frozen 1,296-case comparison with substitute outcomes.

The two mirrored r21_4_3 cases at rank 8 and Plasma Spreader lost in every mode in group 4. In root 240004 Normal, exact reproduction died at 69.45 s after eight accepted unshielded hits. All eight originated from the same real relief actor serial 5, cycles 1 through 8, approximately 7.75 s apart. The pilot returned to x482.18 at contact.

A separate latency-aware avoidance diagnostic extends the lookahead by 0.30 s and discounts that interval from available movement time, without changing the 18-tick physical input FIFO. It still died at 69.45 s with eight contacts (x451.64). A separate +0.15 s aim-only lead diagnostic instead cleared at 55.15 s, with six hits and rank 2 remaining. It changed only forecast lead, not weapon properties, encounter source, damage, evasion or actual command delay. Thus the loss is sensitive to aiming efficiency; it is a genuine defeat under the original policy, not proof of an impossible encounter.

Raw completed diagnostic rows are in V9-Hive-Entry-Diagnostic.jsonl.gz. Unfinished runs or invalid launch attempts are not included. No campaign or scalar tuning was changed.

The same +0.15 s aim-only lead also cleared the regular Bullet Hell case at 77.4 s after seven accepted hits. Bullet Hell ×2 still defeated the pilot at 77.2 s after eight accepted hits (original ×2 defeat: 61.7 s). Each diagnostic matched the frozen certificate and physical 18-tick timing. The archive now contains five completed diagnostic rows; no original benchmark outcomes were replaced.
