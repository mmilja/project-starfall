# RC7 UI polish cycle 02

## Test Lab fitting clarity and accessible readiness

Scope: presentation-only current cyclic RC7, based on the prepared C01 candidate. No changes to equipment, fitting admission, source selection, packet contents, progression, settings schema, audio, combat effects or release. The legacy menu retains its existing visible dropdowns and colors. All existing test assertions are retained.

### Findings from the actual menu implementation

- The campaign Hangar exposes direct specialization choices, but Test Lab required opening a dropdown even to alternate A and B. Its existing metadata adapter already owns selection and selected-effect text.
- The Lab's utility path dropdown advertised path effects even when the existing fitting contract rejected the candidate. A player could select an unsupported utility path and only discover the restriction through a disabled launch.
- Current Lab gear descriptions already honored high contrast; the title, practice-only badge, section captions, boss restriction and packet hint hard-coded their normal colors.
- The real Load/Launch controls offered generic button captions on unavailable or pending actions, even when the existing status label already had the actionable explanation.

### Changes

1. Replace the two current cyclic visible specialization dropdowns with compact direct Stock/A/B buttons. Keep the existing single picker metadata/signal adapter hidden and preserve the selected-effect line, catalog copy and exact draft.
2. Mirror fitting validation on direct utility choices. Disabled controls retain the original incompatibility explanation for mouse and accessibility; selected invalid fits remain visibly rejected until the user changes them. Secondary path selection remains editable, as in the campaign Hangar. The original launch proof remains authoritative.
3. Apply the saved high-contrast preference consistently to the existing contextual Lab copy without adding labels. Retain the amber semantic status cue.
4. Give existing Launch/Load actions stable accessibility names, and expose available, invalid-seed, pending or already-loaded feedback through their descriptions/tooltips, using the existing status and source state.

### Verification status

The container reset during C01 and the child environment became filesystem read-only. Source inspection and scoped GitHub candidate construction are complete; **this exact C02 candidate has not executed locally**. The baseline deficiencies above are directly observable in the previous source, but no new numerical baseline or test pass is claimed.

The expanded existing actual exported UI smoke retains all prior assertions and adds:

- At 100/125/150/175%, actual current Lab direct choices, pressed-state exclusivity, full captions, utility availability against the unchanged fitting contract, actual keyboard and pointer switches without a popup, selected effects, explicit restoration and unchanged nonbanking profile/source boundary.
- Shield Carrier A disabled with the exact existing reason, rejected direct signal, B admitted by unchanged fitting checks, exact draft restoration.
- Actual generated saved contrast/scale settings with contextual copy assertions and exact settings restoration.
- Accessible Load/Launch explanations for an invalid seed and test readiness.
- Native direct-choice captures at 100% and 175%.

Run the full exact-head exported UI and graphical/native gates and inspect those captures before integration. No test coverage has been weakened and no public candidate is published.

### Exact integration fixture correction

Initial exact C02 exported menu check (run 52751268346) recorded 5,369 checks and four failures in the combined Shield retrieval selection/admission assertion, one per scale. The earlier disabled-A/available-B assertions passed. The fixture requested visibility before the gear-dependent wrapped text and HFlow had settled. The candidate correction waits two frames for reflow, ensures the actual B button is visible, waits two further frames, asserts its complete viewport/scroller hitbox, performs the original real pointer click, then independently verifies focus, selected B metadata, pressed state and unchanged Fit.inspect admission with detailed diagnostics. No production code, fallback activation, fixture state assignment or gate relaxation. Exact rerun is required; the suspected layout-order cause is not declared proven until it passes.
