---
name: tcr-write-ticket
description: Writes a clear Inato Notion delivery ticket (FT-xxxx) - user story, behaviours grouped by surface, open decisions for product, and annotated screenshots. Use when the user asks to create, write, split or update a ticket, an epic item or a follow-up ticket in the Delivery Tasks database, or to turn an analysis or a product comment into a ticket.
---

# Write a ticket

A ticket says what changes for which user, in checkable behaviours, with a picture of each UI change. Reference tickets: FT-9814, FT-9815, FT-9838.

## Workflow

1. **Read the sources**: the parent stream / analysis page and its comments (`notion-get-comments`, `include_resolved: true`). The latest product comment wins over the page body. Fetch a sibling ticket to copy its properties.
2. **Check the code** before promising a behaviour: state machine transitions, side-effect handlers (emails, jobs), UI gates. Name real constraints in the ticket ("Paired → Rejected is refused today").
3. **Ask the user** every ambiguity at once (AskUserQuestion). Product decisions the user can't make go into the ticket as open decisions for the product owner, not into a guess.
4. **Make the screenshots** (below).
5. **Create the page** in the Delivery Tasks data source `collection://41d931bb-1320-4bbe-a487-ac766936fb48`, with `allow_async: false`.
6. **Fetch it back**: check the images resolved to `notion-file-block://` and the mentions rendered.

## Properties

Copy from a sibling ticket: `Parent item` (the stream), `Epic`, `Squad`, `Priority`, `Task type: Epic item`, `Assignee` (the user). Set `Blocked by` when the ticket builds on another. `Status`: `Specifying` while a decision is open, else `Ready`.

## Template

```markdown
# What should I do in this ticket?

Context and analysis: <mention url="<stream url>">…</mention>

<callout icon="👤" color="blue_bg">
<b>As</b> <user>, <b>I want</b> <capability>, <b>so that</b> <outcome>.
</callout>

<callout icon="❓" color="yellow_bg">          ← only if decisions are open
<mention url="user://<product owner>">Name</mention> N decisions needed before Ready:
1. <b>UI</b>: Option A or Option B?
2. <b>Side effect X</b>: today <what happens>. Keep or skip?
</callout>

<b>Behaviors — <surface></b>                    ← one group per surface: site list, sponsor tab, domain, site side
- [ ] <observable behaviour, with route / exact label / state name>

<image source="file-upload://<id>" />           ← right under the group it illustrates

<toggle>                                         ← one toggle per UI option when the UI is undecided
Option A — <who>, <where>
- [ ] …
<image … />
</toggle>

# Demo
- [ ] …                                          ← filled later with tcr-demo-steps

# Analysis

# Retrospective
## What went well
## Ideas / improvement areas
## Technical pains
```

Rules:
- A behaviour is observable and checkable: a route, a label in quotes, a state name in `code`. No "improve", no "handle".
- Write every behaviour so it can be demoed on staging: each one becomes a scenario in `# Demo` (tcr-demo-steps). If a behaviour can only be checked in demo or prod, say so in the behaviour ("check in demo").
- Write what is out of scope in a `Scope` list when a nearby feature could be assumed (e.g. "Only Selected → Rejected").
- Domain rules go in their own group, phrased as allowed / refused.
- Side effects (emails, assessments, delivery performance) are always stated, even when the answer is "none".
- Name domain rules after the user story ("selected outside of Inato"), not the technical condition ("without enrollment plan").

## Annotated screenshots

Start from a real capture: a screenshot of the app, or an image already in the stream (`notion-get-file-download-urls`, then `curl` it into the scratchpad). Then:

1. Look at the image (Read) to get pixel coordinates.
2. Write a JSON spec and run `python3 -I scripts/annotate.py spec.json` (ops: `cover`, `box`, `strike`, `text`, `label`; see the docstring).
3. Read the output image and fix overlaps or leftover marks before uploading.
4. `notion-create-file-upload` with the filename, then `scripts/notion-upload.sh <upload_url> <authorization header> <file>`. Use the returned `file-upload://<id>` as the image source.

Annotation conventions: red boxes on what changes, red strike-through on what is hidden, one red caption naming the option and the actor. Mock new columns or buttons by covering the old pixels and drawing text; don't leave the old caption of a reused image.
