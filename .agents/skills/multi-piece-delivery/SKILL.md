---
name: multi-piece-delivery
description: >-
  Load before splitting a build into several parallel pieces, before commissioning or re-commissioning a review of such a piece, and when the same point is rejected twice.
user-invocable: false
metadata:
  internal: true
---

# multi-piece-delivery

Rules for a build delivered as several parallel pieces.
Agree the rules early, keep pieces few, combine early, and let review and test capacity set the pace.
The selected delivery path still owns its own review, validation, and merge authority; `AGENTS.md` section 7 and `ask-user-authority` win wherever they apply.

## Before building

1. **Definition of done first.**
   Every brief carries the reviewer's checklist and the blocking rule in "Reviewing" below, so the worker builds to the same bar the reviewer applies.
2. **Split by what can merge on its own.**
   Use the fewest pieces that each land independently; idle workers are not a reason to split further.
3. **Shared parts first.**
   When two pieces need the same helper, one owner lands it before the others start, and the other briefs name it.

## While building

4. **Limit work in progress.**
   Run as many workers as review, test, and usage capacity can absorb; hold the rest at a clean commit, starting with the work closest to merging.
5. **Every input ends in a known result.**
   Each input is accepted, refused with a reason, or skipped and counted where an operator sees the count.
   Code that reads outside data is tested against malformed, duplicate, missing, empty, wrong-type, and near-miss input before review.
6. **Combine early.**
   Test the pieces merged together as soon as two of them are green, before either one's final run.

## Reviewing

7. **One combined review, then deltas.**
   Review a workstream once at its combined head; each later round covers only the fix diff and the findings still open.
8. **Two rejections on one point change the method.**
   Write the complete rule as a table with one test per case, or move the point to the piece that can actually close it, before another round.
9. **Block on real harm, track the rest.**
   Every review brief states this severity scale:
   - High or medium, blocking: wrong, lost, or exposed data, or broken behavior, on realistic input.
   - Low, tracked as a follow-up: a contrived case that fails safely.
   - An open security, data-loss, or silent-omission finding is blocking however unlikely its input looks.

## Running it

10. **Automate what must always happen, and confirm rule changes arrive.**
    Tests, merge conditions, and bulk launches run from scripts that report what did not happen.
    After changing a rule, search every brief, include file, and running worker's instructions for the old one; the change is done when none still carries it.
