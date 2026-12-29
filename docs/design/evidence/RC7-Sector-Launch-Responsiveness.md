# RC7 sector launch responsiveness

Status: isolated prototype measured; first eight certified source-root cases and 108 integrity assertions passed on matching-engine exported test pack. Full 48-root proof matrix and required Windows verification are release-independent merge requirements. No balance or gameplay content changes.

## Reproduction and diagnosis

The published RC7 L42 PCK, with the generated historical profile and matching Godot 4.7.2 headless Linux engine, took 19.37 seconds from Normal Hangar Launch until the actual sector scene was present. Return to Campaign took 590.6 ms. The scalar price lookup optimization reduced return to 26.4 ms but sector entry still took 18.02s.

A local instrumentation-only pack with the same source captured 19.09 seconds for sector launch. It showed 14 base source compilations, 13 base validation calls, seven strategy compilations and six strategy validation calls (timings nest, so do not sum them). The validators rebuild the same independently generated expectation each time another component needs the same candidate. A single strategy compile took about two seconds; reconstructing repeatedly dominated entry time. This is separate from the menu callback and graphics performance bottlenecks.

## Scope and guardrails

An isolated RC7 process can keep up to two independently constructed reference snapshots in each validator, keyed only by the identical in-process candidate dictionary, not by a broad route or seed key. There is no cached acceptance/authorization or skip of an actual candidate comparison. A distinct object always requires independent reconstruction. Preserve every prior read-only, version, recipe, receipt shape, exact field, base validation and current source-signature check. Recheck the base mode on a strategy reference cache hit. Expected data is detached and recursively read-only; any non-plain values outside the excluded source resources disable caching. The demonstration reference is rebound to the same current revalidated base that a fresh reconstruction uses before the same equality check. No candidate runtime resources are used as independent expectations or shared between sorties. Cache is in-memory, bounded, and enabled only for the actual cyclic RC7 export and revision 20. Older authoring and test paths use the original verification method.

## Evidence and qualification

- Local experimental pack: matched Normal launch 6.53 seconds, return 42 ms. This is about 66% shorter than the published baseline; the comparison is CPU-side/headless, not a native Windows or user PC claim.
- `tools/rc7_reference_cache_smoke.gd`: exact bank roots, both seeds in all four Orbital modes; 108 assertions passed including altered live source resources, altered base resources, nested gate facts, distinct forged debit and altered demo references on a warm cache, and restoring correct facts. Actual cyclic entry and Retry must also pass.
- The opt-in `rc7-reference-cache-check` job runs all six sectors in parallel, both roots per mode (48 source cases); each runner exports locally and never uploads its PCK. Full required Windows checks still apply. The previous serial release gate remains unchanged.
- If any source signature, field comparison, current base check or mutation-rejection test differs, do not merge. Further performance work requires evidence, not relaxed proof checks.
