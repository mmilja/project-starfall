# RC7 Hangar equipment UI pass

Status: second menu UI pass implemented, local matching-engine and existing shared Hangar assertions passed; exact CI/native captures pending. Builds on the campaign navigation pass, not a balance or fitting change.

## Decisions

- Three consistent ceramic cards identify Primary, Secondary and Utility by existing category glyphs. Each contains the existing icon-equipped module picker and concise practical role summary. Primary shows its real representative preview pattern; secondary gives the actual stock charges; utility describes its actual role. The ship preview stays beside the cards at 100% and stacks at higher UI scales.
- Stock/A/B controls belong inside their Secondary or Utility card, with one active choice and a clear selected checkmark. The visible direct path buttons use the same validated hidden adapter and existing fit contract. Rank-five specialization preview is labeled once; it is independent of the primary weapon preview tier. Unavailable choices remain visibly disabled and retain tooltips. Do not silently substitute gear or paths.
- Keep launch/status prominent from the previous pass. No duplicate detached role description block, no new artwork or changed statistics. Comparison, current/previous/last fitting preference, recovery roadmap and actual ownership rules remain intact. Historical internal qualification layouts are untouched.

## Verification

The existing exported `tools/rc7_campaign_tabs_smoke.gd` now exercises the real Normal Hangar at 100/125/150/175% with fresh and populated profiles, and all three unlocked alternate mode Hangars at those scales. Assert visible category icon/role, actual selected module icon, horizontal fit of all visible equipment controls, hidden adapter and visible path cards inside their owning card, and actual focused input changes A/Stock and restores prior choice. 2,421 assertions passed on local matching 4.7.2 pack. Existing Q15 all four shared Hangar checks passed, including unavailable pairings, comparison, previous fitting and exact launch admission. Keep the existing focused Windows and full checkpoint; run the exported UI diagnostic and inspect native screenshots before final approval. No claim of graphical quality from headless checks alone.
