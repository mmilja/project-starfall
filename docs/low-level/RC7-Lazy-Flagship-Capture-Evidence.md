# RC7 matched lazy flagship native capture evidence

The target-specific exact C4 native graphical art gate (run
52994552194, artifact 18342906480) passed all 18 original processes,
nine matched predecessor/candidate boss captures and 375 original
checks. Exact predecessor `28600888489a4ee050dae25850beb3b82af53ad7`,
candidate `bbe2cfcc17d6453b754cac824b3ff4d6a8c5c276`.
The original 4,790,633-byte ZIP SHA-256 is
`d91f133036e4250848d3c0d43fa06f344ed986bec5be10c0a6f88f4ec76b2500`.
Its original matched summary SHA-256 (native Windows CRLF preserved) is
`d75d50099b38f159a5165ed8ff6cba36a2b0441835fc2bf205d219840c3069b4`.

All 9 original boss ROI PNG pairs were byte-equal, as required; the
full-frame PNGs were also byte-equal in this observed experiment.
All nine cases preserved exact original geometry, current or legacy
route and rank, texture content, source/receipt facts and isolated
profile/save bytes. The cached original hull resources were three
versus zero at title, six versus one at natural boss mount, and six
versus zero after returning to title. The title resource count was
457 versus 454. These are native texture residency/resource results,
not a measured total memory or startup speed gain: the candidate title
static memory monitor was 1,116–2,788 bytes higher in these cases.

## Evidence integrity improvement

The previous comparison required valid-looking PNG headers and
byte-identical paired boss PNGs, alongside the exact original logged
receipt fields. It did not independently bind the file's decoded pixels
to the GDScript receipt or verify that the saved boss PNG was the
corresponding part of the full viewport. Identically substituted
files could therefore satisfy the header/parity check.

The enhanced verifier preserves every old comparison. For each
original arm it also validates its completed check marker, actual
viewport and authored ROI dimensions, CRC-checked PNG decode,
exact crop of the saved full frame, and the Godot-reported SHA-256 of
the hex-encoded RGBA pixels. It reports whether full-frame PNGs
happened to match but does not require full-frame equality: unrelated
pixels outside the boss ROI may legitimately change. It reuses only
pure decoded pixels when the original encoded files are exactly
byte-identical within one pair, with no persistent cache, no source
proof reuse and no omitted actual capture or process.

The same original C4 native artifact independently passed the
stricter verification: 18 capture receipts bound to actual PNGs,
nine original unchanged ROI comparisons and nine observed exact
full frames. Synthetic mutation tests (using valid substituted PNGs,
wrong dimensions/malformed receipts, missing actual completion
marker and mismatched full frame crop) reject the failure modes;
permitted changes outside the boss ROI remain accepted. Unit tests
are included in the existing fast Python step, not a new job. No game
source, original art assets or visual expectations changed. This is
stronger evidence, not a CI speed claim.

Independent actual replay of the retained native artifact with this
guard took 9.615s locally using exact per-pair PNG-byte decode reuse;
uncached independent pixel decode of all 36 files took 21.910s in the
same shared Linux environment (not a controlled Windows speed
comparison). New matched report SHA-256
`2e9813846ce0cd0089d9117a0f12d93241ee01b07f60b9a2bd14a89a2e11fffd`.
On a disposable copy of the real artifact, substituting the same
valid Crimson boss ROI PNG into both Orbital Normal arms while keeping
their actual viewport and receipts intact passed the prior verifier
(exit 0) but was correctly rejected by the new verifier (exit 1,
"saved boss PNG is not the actual full-frame crop"). The original
downloaded artifact was not changed by this mutation test.
