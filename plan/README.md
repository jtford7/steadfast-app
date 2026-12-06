# Steadfast: the plan

> "Blessed is the man who remains steadfast under trial, for when he has stood the test he
> will receive the crown of life, which God has promised to those who love him."
> — James 1:12 (ESV)

**What this is:** a Christian accountability and parental-protection app — a low-cost
alternative to Covenant Eyes for people fighting pornography and for parents protecting
their kids' devices.

**What this is:** an independent project, with its own repo, plan and brand. It isn't part
of Digital Blind Spots' offer or operations.

**Status:** building the Android foundation (started 2026-09-20). The legal home (which entity
publishes it) is deliberately undecided. The options are Digital Blind Spots LLC, Turn Two
Ministries, or a new entity; see the plan, §7 (S-01).

## Files

| File | What it is |
|---|---|
| [steadfast-plan.md](steadfast-plan.md) | The overall plan — mission, product, technical approach, costs, open decisions |
| [action-plan.md](action-plan.md) | What happens next, in order. Start here when you sit down to work |
| [inspiration-content.md](inspiration-content.md) | James 1:12 and the scripture themes for the site carousel and app loading screens |
| [research.md](research.md) | Outside evidence behind the product case, with the caveats on quoting it |
| [brand-notes.md](brand-notes.md) | Rainbow logo, blue/yellow/off-white palette, type, voice, and a link to the screen mockups |
| [mockups/](mockups/) | Static HTML copies of the six design screens. Open `mockups/index.html` in a browser |
| [../build-guides/](../build-guides/) | The files you feed to Claude / ChatGPT while coding, so the AI keeps the rules in mind |

## Working rules for any AI tool touching this folder

1. Read `build-guides/ARCHITECTURE.md` and `build-guides/PLATFORM-QUIRKS.md` before writing code.
2. Any number in these files that isn't marked **verified** is a planning estimate. Don't
   repeat it publicly until it's checked.
3. When you learn something durable (an API limit, an Apple rejection, a decision), write it
   into `build-guides/DECISIONS.md` or `PLATFORM-QUIRKS.md` before you finish.
