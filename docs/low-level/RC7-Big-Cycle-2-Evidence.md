# RC7 big cycle 2 – runtime and UI audit

## Scope and baseline

The owner counts all performance, UI and CI work through PR #537 as
one large cycle. This second cycle audits the completed baseline
`644d8513abc7dda31d950df4235a671be2f34345`. Changes must preserve
gameplay, balance, source admission, progression, visual asset identity,
and all existing verification. The existing public RC7 release is
unchanged. Never treat a headless timing as human graphical performance.

## Runtime fixes

The backdrop script eagerly loaded all six full background images and
six decorative edge images. Only one of each is used by a particular
sector. Preserve every route mapping, drawing coordinate, tint and
parallax equation; resolve the selected route's textures only when needed.
The six fresh-process residency cases show one base and one edge texture
instead of six plus six. A new cold-process regression check verifies
actual route reconfiguration, unknown-route fallback, texture paths and
one-of-each residency on each route; the existing R11 real-sector test
still checks all 12 motion/static cases and profile/seed/ledger behavior.

Local Godot 4.7.2 paired cold operation timing sweeps measured medians
35.9→10.9ms and 62.24→13.62ms (shared-host variation). Decoded texture
data SHA-256 matched exactly for six base plus six edge images. These
are this specific asset operation's latencies, not total launch time or
FPS. The integrated local R11 check passed 12 rows, peak .314, zero
failures. The final candidate requires native graphical verification.

### Rejected experiments

- Reduced-effect fitted ship presentation already guards dirty redraw.
  Avoiding identical color writes was worse (44→50ms/100k isolated);
  cached child references gave a microbenchmark improvement but actual
  feedback loop 20k calls was inconclusive (72.5→70.4ms motion off,
  72.0→73.5ms motion on). 192 real feedback and 90 fitted-art checks passed.
  Do not ship either change.
- Display topology polling is throttled; cue selection uses current-key
  guards. Existing smooth parallax requires per-frame redraw. Native
  graphics evidence is needed before speculative batching.
- For canonical source facts, using a local non-shipped primitive typed
  array snapshot specialization on eight actual Final Armada roots
  produced 192 exact canonical JSON byte comparisons, 6877.377→6796.988ms
  aggregate snapshot+serialization (1.17%, inconclusive). Keep the
  original recursive facts and every exact source authority check.
  Do not claim cooperative admission or cancel is implemented. Its
  [proposed contract](RC7-Cooperative-Sector-Preparation-Plan.md)
  remains intentionally separate until the transactional seam can be
  proved independently.

## UI fixes

1. Test Lab path selectors use the same actual module path captions as
   Hangar, retain Stock/A/B metadata, explain invalid utilities and why
   boss-only is unavailable.
2. Actual saved high-contrast settings recolor the current settings
   labels, hints, sections and value readouts without discarding focus,
   scrollbar state or the independently adjustable warning sample.
3. Give the warning brightness sample its own accessible description.
4. The fitting source can be selected again to restore the captured
   source draft. It is not a new progression or fitting operation.
5. The Lab pause button names its actual destination, keeping the
   existing nonbanking return handler and packet selection.
6. Keyboard and controller cancel both leave the training briefing
   through the existing return path with Extras focus.

The actual exported matching-editor headless UI test passed 3,614
assertions at all four scales, including added popup-reselection,
immediate contrast, preview isolation, module captions, and live Lab
and practice return assertions. Native GUI layout, popup and lifecycle
checks remain required. These fixes do not alter any gameplay control
mapping, saved fit eligibility, bank, encounter or release rules.

## CI

See [CI scheduling](RC7-CI-Recovery-Proof-Scheduling.md) for the separate
concurrent scheduling change, its exact structural equality, and
projection limitations. A new cold-process residency regression is
additive to the complete Windows gate.
