# RC7 cycle 21 — exact seed-input assertion admission

The earlier stale Results count blocked a real passing exported menu probe. Seed
input has the same multi-location risk, with different counts because actual
graphical clipboard input adds two checks. Keep the two existing mandatory
checks, exact success markers, and all input assertions. A graphical run must
never fall back to the headless inventory if the clipboard backend fails.

The source declares 7 headless and 9 graphical checks, chooses by actual
DisplayServer mode, and rejects an incorrect count before emitting the marker
and exiting. The fast selector requires those declarations, guard and exit
sequence, exact mandatory menu and native lifecycle workflow markers, and
focused registry marker. Each remains fixed rather than accepting a generic
"failures=0". Eleven stale/relaxed/duplicated marker and guard mutations are
rejected by the selector self-test. No new required job, no workflow or game
source changes, no removed tests. This is a gate consistency correction, not a
measured runner-speed improvement.

## Local physical evidence

Exact predecessor C20 d636f5d26eec8f2cdf89887e0774d9e577dc7f89; game tree
6d4593adf410c01b4570c8dd2d7fd4d722fb43b4. Actual exported game package with
matching game tree, archive SHA-256
a42ad78b64f484203fdb0f27a3e5c033400d1ebc834f980eaff945bcb6bc2bb7, engine
4.7.2.stable.official.ed1daf0bf, tested in a fresh isolated profile using the
required headless command and unchanged actual typed inputs.

- Success: exit 0, `LAB SEED INPUT native_paste=false checks=7 failures=0`,
  no script/error marker. Raw log SHA-256
  2b2c84db9a5881393d465f28ab7234717e14909c82ff9efd5835d87012431d13.
- Negative runtime control: only the disposable headless expected declaration
  changed to 8, same package and new isolated profile. All seven checks still
  ran; explicit expected=8 actual=7, marker failures=1, exit 1. Raw log SHA-256
  41e7b53e0c01f86e14998c20afdebc90be4563c9642ea01b27299c72e119d522.
- Fast selector: Results 6 negative cases, seed 11, 9,538 existing label
  comparisons, all passed.

The actual graphical clipboard backend passed the original native proof in C8
(PR #588, `native_paste=true checks=9 failures=0`). The new guard's graphical
arm remains subject to ordinary mandatory native lifecycle verification. No
additional hosted measurement was launched and no new native pass is claimed.

The cloud worker was subsequently reset, so the raw local files are no longer
available. The implementation and evidence metadata above were reconstructed
from the witnessed exact results and matching game tree; no fresh raw hashes
are implied.
