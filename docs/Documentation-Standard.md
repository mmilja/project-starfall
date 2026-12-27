# Documentation standard

**Goal:** someone unfamiliar with Starfall should understand the game, then find a specific system and its implementation without reading the full project history.

## Organization

1. **High-level**: vision, scope, approved decisions, restrictions and deferred proposals. Why are we doing it?
2. **Mid-level**: system behavior, player experience, state transitions, contracts and acceptance. What should happen?
3. **Low-level**: implementation plan, file and symbol references, test commands, interfaces and failure handling. How is it implemented and verified?
4. **Evidence and history**: source-bound results, archived decisions, prior experiments, historical plans and release receipts. What did we observe at that revision?

Start with the appropriate level. A decision belongs at the level where it is made, with stable IDs for cross-level links. Higher-level restrictions constrain lower-level choices; a lower-level decision may refine its parents, but not silently change them. Link to applicable parent IDs and down to implementation or evidence. Keep a single authoritative explanation of a concept; link it, rather than repeating it in several places. Existing document locations remain stable; use the levels as navigation groups. New records belong at their natural level, with smaller, focused sections rather than another giant all-project plan.

## Writing style

- Use plain, direct, professional English. Prefer active voice, short paragraphs and a descriptive heading. State the outcome or rule first, then the reason.
- Introduce a concept before using an abbreviation or implementation term. Define potentially confusable terms once and consistently link the definition.
- Use the exact same names for systems and modes: **Normal**, **Expert**, **Bullet Hell**, **Expert Bullet Hell**, and diagnostic **Bullet Hell ×2**. Use **primary tier** for temporary rank, **equipment** for owned fittings, **hazard channel** for concurrent threat allowance, and **flight path** for enemy movement. Do not use “lane” to mean both a position and a channel.
- Separate a **decision** (approved requirement), **restriction** (what must not change without approval), **goal** (a target whose success must be measured), **proposal** (not authorized implementation), and **evidence** (measured result at an exact source).
- Use a table for exact values, comparisons and traceability. Give units and denominators; distinguish actual vs nominal, isolated vs full-sector and clear vs defeat vs unfinished. Avoid unsupported adjectives or vague claims of “fully verified.”
- Keep raw logs, large matrices and historical measurements in evidence rather than repeating them in narrative. Write a short summary with the evidence link and its limitations.

## Document format

Use the relevant sections only; don't pad a concise note to match the template.

| Section | Contents |
| --- | --- |
| Title and status | Clear name, level, status (proposed / approved / implemented / qualified / historical), date and source or PR if applicable. |
| Purpose and context | What problem the document addresses and why it matters. |
| Concepts and decisions | Define terms before first use; link governing decision IDs and sources. |
| Restrictions / out of scope | Explicitly state what must be preserved or is not authorized. |
| Design or implementation | Describe the actual behavior/flow, then technical detail as appropriate for the level. |
| Verification and open questions | Observable acceptance criteria, exact evidence, known limitations and what still requires human review. |
| Related documents | Link up to the governing decision, down to the actual system or implementation, and across to relevant evidence. |

## Maintenance and review

When approving a change, update the appropriate decision register ([high](high-level/Decisions-and-Restrictions.md), [mid](mid-level/Decisions-and-Restrictions.md), [low](low-level/Decisions-and-Restrictions.md)), its parent/child decision links, affected system index and implementation link. When only evidence changes, update the evidence record instead. Keep dated historical decisions and measurements intact; add a clear supersession or historical label where readers might mistake one for current guidance. Check links and test commands on the actual branch. Do not change gameplay, CI thresholds, or release acceptance through a documentation-only change.

For a new PR, confirm: applicable decision IDs and restrictions are explicit; concepts and wording are consistent; provisional claims are labeled; the correct source/evidence is linked; there are no broken newly introduced links; no unrelated historical files are removed.
