---
name: tcr-demo-steps
description: Writes and verifies the demo steps of an Inato Notion ticket - the steps another engineer follows on staging to assert the behaviours the ticket changed. Use when the user asks for demo steps, to prepare a demo, to fill the Demo section of an FT ticket, or when a ticket moves to the Demo status.
---

# Demo steps

Demo steps let another engineer reproduce, on staging, the behaviours a ticket changed, and tick each one off. Every step you write must be one you walked yourself on staging.

## Format

One numbered scenario per behaviour. Actions are plain bullets, assertions are checkboxes.

```markdown
**1. <behaviour, in one line>**

- Go to <full staging URL> (<trial or site name>, <menu path>)
- Click <label>
- [ ] You should see <exact label or value>
```

## Rules

- Assert only behaviours the ticket changed. Anything else on the page (row counts, unchanged chips, filters) is at most a way to point at the right row.
- No login line: the tester is always logged in as an internal user. Mention a role only when a step needs a different one.
- No setup line when the staging seed already has the data. When it does not, write a step `0. Setup` that creates it through the UI, attach any file it needs to the ticket (`notion-create-attachment`, then `<file source="file-upload://…" />`) so the tester downloads it, and name a fallback trial in the same state for when someone already ran the demo that day.
- A demo must be doable by the next engineer, today and after the nightly reset. Never leave the data used up: a step that changes data (select, reject, upload) consumes it.
- Write labels and values as seen on staging, not as expected from the code. Chips and headers may be uppercased by styling; write the text as it is in the code.
- Name rows by something stable and visible (site name), never by position.
- Cover the main behaviour, then the opposite case (for example a trial where the new value never appears).
- If a case cannot be shown with staging data, do not write a step for it; tell the user which case and why.

## Workflow

1. Read the ticket (Notion) and the diff of every PR linked to it; a ticket often has several. List the behaviours that changed.
2. Wait for the deploy. A PR is on staging a few minutes after the `mark_ci_ready_for_deployment` job of the CI run on its merge commit succeeds. Confirm on the page itself, not from CI.
3. Find the data with the staging database (`tcr-db-connections` skill, read-only): which trial or site shows each behaviour, and which one shows the opposite case. Staging and local are seeded with the same fixtures and ids, but only staging data counts.
   - Staging is reset to the seed every night (around 00:00 UTC). Data found yesterday may be gone: query again before clicking.
   - When the seed lacks the data, read the code path that creates it before trying the UI, and list its preconditions (for example: pairing a sponsor-sourced site needs a trial open for application and a scope that includes sponsor sites; the sponsor list CSV needs a non-empty `site_contact_emails`). Processing failures are often silent on the page: check the database after each setup action.
4. Walk every step on `https://marketplace.staging.inato.com` with Claude in Chrome.
   - If the page is the login page or a site-user page, ask the user to log in as an internal user (`+internal` address). Never type credentials.
   - The first load after login can redirect to the home page: open the URL again.
   - After each navigation, wait a few seconds and check the trial name in the left panel before reading the page. The previous page can still be in the DOM.
   - Do not click anything that saves on staging (scope cards, uploads, form submits) without the user's go-ahead.
5. Reset what the walk changed (see below), so the data is fresh for the tester.
6. Show the draft to the user. Say which lines were seen and which cases are missing. Apply their corrections.
7. Only after the user validates: write the steps into the `# Demo` section of the ticket, replacing only the `- [ ] …` placeholder. Fetch the page first and keep the user's own edits.
8. To be sure the steps work as written: reset, run them exactly as written on the ticket, then reset again.

## Reset staging after a demo

When the user (or you) ran a demo that changed data, revert only the rows the run created, so someone else can run it. Staging writes need the user's go-ahead.

1. Find the rows the run created (filter on the demo site and trial, and `created_at` of the run). Leave seed rows alone (seed `created_at` is old, e.g. 2021).
2. Back up each row as JSON in the scratchpad (`select row_to_json(t) …`).
3. Revert in one transaction: soft-delete (`deleted_at = now()`) rather than delete; restore aggregates to their seed shape (e.g. `trial_sites.data` without `sponsorList` and with `sponsorSourcedSites = []`).
4. Check the page shows the fresh state again.
5. On the ticket, untick every `- [x]` in `# Demo` and remove run notes (dates, "✅ done"), so the next tester starts clean.

## Example (FT-9762)

```markdown
**1. Sponsor sites show "Outside Inato", Inato relevant sites show "In Inato"**

- Go to https://marketplace.staging.inato.com/trials/68a422c7-be0e-41df-8a0a-44572dfe3a22/setup/scope (trial "GLOBAL-PUB-OPP-PREFERRED", Trial settings > Site list)
- Scroll to "Sites to pair with this trial"
- [ ] You should see a "Feasibility" column, between "Source" and "Trials in DA - 5Y"
- [ ] The rows "Site 001" to "Site 006 … PharmaCorp respiratory" have the chip "Sponsor Site" and Feasibility "Outside Inato"
- [ ] The other rows have the chip "Inato relevant for DA" and Feasibility "In Inato"

**2. A trial without sponsor list shows only "In Inato"**

- Go to https://marketplace.staging.inato.com/trials/d4b5c8e1-2f3a-4c6b-8f0b-1a2b3c4d5e6f/setup/scope (trial "EHRRun")
- Scroll to "Sites to pair with this trial"
- [ ] Every row has Feasibility "In Inato"; no row shows "Outside Inato"
```

## Example with setup (FT-9815)

```markdown
**0. Setup: pair a site doing feasibility outside Inato** (staging resets every night)

If "Site US - Showcase patient access" is already in this trial's site list today, someone already ran this demo: use trial "GLOBAL-PUB-OPP-4" (id `fc3374ae-…`) in every URL below instead.

- Download this sponsor list: <attached sponsor-list.csv>
- Go to https://marketplace.staging.inato.com/trials/d430eba4-5a62-4a83-a758-4b89aeea2dee/setup/scope (trial "GLOBAL-PUB-OPP-3", Trial settings > Site list)
- Under "Your site list (CSV)", drop the file and click "Send file"
- Wait about 1 minute, then reload the page
- [ ] The row "Site US - Showcase patient access" shows Source "Sponsor Site", Feasibility "Outside Inato" and Pairing status "Site paired"

**1. An internal user marks a paired site doing feasibility outside Inato as selected**
…
```
