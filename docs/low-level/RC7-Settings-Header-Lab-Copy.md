# Settings navigation and Test Lab footer

## Intent and scope

Native RC7 screenshots from 5ff68ba show the 175% Controls page after
binding capture/cancel; the entire heading and page-tab row have scrolled
away. The user must scroll back to change settings page. Keep category
navigation and Back visible, using the existing independent Hangar body
scroll layout. The heading, tabs, Back, settings row contents, feedback
and reset action retain their existing roles and behavior. Display preview
confirmation remains a separate screen. No profile, balance or gameplay
change.

At 175% the Test Lab title badge and repeated calibrated status occupy
multiple lines above and below the scroll area. Shorten both in the
current Ceramic presentation. The badge still says practice/no progress
or records; the calibrated status still identifies L42/full warnings, and
the calibrated source tooltip retains the full finite-comparison label.
The fixed launch/back actions, packet controls and packet metadata are
unchanged.

## Verification

The original Settings drag and identity probes still check the same
content, using descendant lookup because the settings body is nested in
the scroller. The Settings drag probe additionally checks all four pages
at all four scales: heading navigation and Back stay inside the viewport
and maintain their geometry when the body scrolls to the end. The
campaign smoke verifies the Hangar body is removed when Settings opens,
while its replacement settings body is scrollable and navigation pinned.
The existing settings interaction and actual campaign/flight/Lab tests
remain required; this change adds no separate gameplay path.

Exact Godot 4.7.2 staged export and headless checks verify layout,
pointer, settings persistence and transition behavior. Native Windows
captures and the complete high-risk integration gate are required before
merge; local headless checks do not prove native graphical usability.
