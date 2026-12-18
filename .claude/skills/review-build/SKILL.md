---
name: review-build
description: Review a finished FamiliarPad build before the author sees it - the built-in code review plus this repo's rules, spec and mockups. Use after a big build (a feature, a redesign, a batch of fixes), not on every push.
---
# Review a build

A second, fresh read of the work, so the author is not the first tester. Run it once a build is done
and its tests pass, before telling the author it is ready. Not for every small push: each review
costs a few minutes and tokens.

1. **The range.** The build's first commit's parent is the base (`git log --oneline` to find it).
2. **Code review.** Run the built-in `code-review` skill at `medium` on `<base>..HEAD`. Give it the
   target only, not your own view of the work, so its read stays independent.
3. **This repo's rules**, checked by hand on the same diff (CLAUDE.md has the full text):
   - Blizzard's exact strings in Title Case; a button is a token (`{lt}`), never a written name (rule 8).
   - Every picker of actions: one row of tabs on top on L2 / R2, all in view, D-pad Up reaches it (rule 10).
   - A game-interaction change read how the game and Controller Forever do it: evidence, not the
     answer; facts only, own code.
   - The game's windows are never opened, closed or hidden by FamiliarPad (rule 11).
   - Every new file that listens, hooks or ticks is a `ns.Part` and uses its doors (rule 14).
   - Reuse: no second list, helper or widget for a thing that already has one (rule 9).
   - New game facts are in `docs/facts/`; an in-game failure has its `Twin:` test line.
   - No personal name anywhere (rule 12).
4. **The spec and the mockups.** The build matches its board and spec section; the board moved to
   "Built" and any board it replaces went to `archive` (CLAUDE.md "the live pages").
5. **Hack check** (CLAUDE.md, "Design before code"). Passing tests do not settle this. For each fix or
   design change in the diff, write one line: the cause it answers, and whether the cause is gone. A
   change that leaves the cause and adds a setting, a flipped default, a flag, a fallback, a special
   case, a second copy kept in step by hand or a nudged number on top is a hack; so is a thing left with
   two owners or two saved places. For each hack found, the review says three things: the cause, the
   change that removes it (what goes away, and its size), and that it is not ready. Never pass it, and
   never trade it for a smaller hack. Where removing the cause changes who owns a thing, where it is
   saved or what the player sees, it goes to the author on a card (remove the cause, recommended; keep
   the hack, named as one) and nothing more of it goes to main until he answers. A setting he asked for
   by name is not a hack.
6. **Fix and report.** Fix what is real, run `python .githooks/guard.py test`, push. Then tell the
   author in a few lines: what the review found, what was fixed, what still needs his eyes in the game.
   A finding you judged wrong is named with the reason, never dropped silently.
