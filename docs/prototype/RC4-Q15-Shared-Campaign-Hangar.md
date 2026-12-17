# RC4 Q15: use the same fitting view across current modes

Normal, Expert, Bullet Hell, and Expert Bullet Hell now use the same fitted-ship and rank-preview component, equipped/previous/preset source selector, and owned-module picker. This also applies when opening a fitting from a completed campaign offer or continuing a current journey. Known unowned equipment stays visible, labelled, and disabled; an unavailable saved selection is not silently replaced. The preview rank is illustrative and cannot change the run's actual entry rank.

The current mode owns what can be opened, which fit is valid, what can launch, and whether a record can be saved. Shared display code has no unlock, save, or launch authority. Old qualification briefings retain their separate presentation and menu IDs; current mode admission, replay, and focus/return behavior remain on the existing routes. Q19 handles stat comparison and broader settings/briefing layout, not this PR.

The direct smoke test covers all four current fitting presentations, lock handling, and preview isolation; the existing full-mode native UI smoke also explicitly checks the shared component when opening genuine Bullet Hell and Expert Bullet Hell records from title and standalone replay. The full campaign smoke continues to exercise genuine cold-mode admission and continuation.
