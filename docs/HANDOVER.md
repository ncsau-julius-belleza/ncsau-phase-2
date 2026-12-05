# Handover: NCS Student Journey Phase 2 v2 (state at 6 December 2026, after configuration data)

Read this first in any new chat. The full working files are on the user's computer in `C:\StudentJourney\SolutionKit` (git repository `ncsau-julius-belleza/ncsau-phase-2`, private).

## Who and what
- User: one-person Power Platform and Copilot Studio Principal Consultant at NCS Australia.
- Goal: one-week demo of the MVP Future Student journey (hero persona Alex), plus a continuation plan.
- Environment: https://ncsaueducationdemo.crm6.dynamics.com/
- Target solution: `NCS Student Journey Phase 2 v2` (`ncsau_NCSStudentJourneyPhase2v2`), publisher `ncsau`, live option value prefix **15082** (new values from 150820000).
- Not to be touched: `NCS Student Journey Phase Two` (`NCSStudentJourneyPhaseTwo`), owned by another team, sharing some tables.

## Rules agreed with the user
1. Dataverse, flows, apps: skip anything that exists; never modify existing columns, choices, forms, flows. New columns on existing tables are allowed. Log skips in `docs/EXISTING_COMPONENTS.md` section 8.
2. Power Pages and Copilot Studio: to change an existing component, duplicate it with suffix `_phase2` (URL `-phase2`) and change only the duplicate. New pages and agents also carry `_phase2`. Log in section 9.
3. Publish only touched components (never Publish All, to avoid publishing the other team's drafts).
4. Australian English, DD Month YYYY, no em dashes. Fictitious data only.

## Key documents (in `docs/`)
| File | Purpose |
|---|---|
| `REQUIREMENTS.md` | Hero scenario HS-01 to HS-12, workstreams, 59 FRs with demo scope, conflicts C1 to C10 |
| `DESIGN.md` v0.2 | Data model (sections 3.2 to 3.4), lifecycle, UI, flows F1 to F12, agents, demo data (section 9) |
| `ENVIRONMENT_CHECK.md` | Live environment findings that drove v0.2 |
| `ASSUMPTIONS.md` | A1 to A25 |
| `BUILD_PLAN.md`, `BUILD_LOG.md` | Day plan with checkpoints; progress log |

## Key design decisions (v0.2)
- Reused existing tables with new columns: `ncsau_application`, `ncsau_applicationdocument`, `ncsau_checklistitem`, `ncsau_programintake` (in place of a new Intake table), `ncsau_agentactionlog` (existing, unaudited, A24), plus `lead`, `contact`, `incident`.
- Existing local `ncsau_ApplicationStatus` used with a mapping (C8): Draft, Incomplete (Action Required), Submitted, Ready for Assessment, Under Assessment, Pathway Review, Assessed, Withdrawn. "Ready to Submit" = completion 100%.
- `ncsau_ApplicationNumber` is an existing autonumber `{SEQNUM:4}`; keep it (no APP-000123).
- Hero course: existing **Pre-Master's in Technology (NCS-PMT-101)**; pathways: Bachelor Pathway in Artificial Intelligence (NCS-AI-301, rank 1), Diploma of Cloud Technology (NCS-CLD-101, rank 2). Personas: Alex (hero), Priya (Bachelor Pathway in AI, Offer), Sam (Diploma, Manual Review and handover).
- Intent scoring uses existing `ncsau_eventtype` labels only (C10).
- `edu_courseapplication` not used.

## Done
- Day 0: tooling, solution created, solution cloned to `src/solution`, Power Pages site downloaded to `src/powerpages`, environment check.
- Day 1 schema: `scripts/Ensure-DataverseSchema.ps1` (driven by `src/schema/schema.json`) created 14 global choices, 9 new tables, 117 columns, 31 relationships, 2 alternate keys; 8 existing tables included without subcomponents. Re-run `-WhatIf` shows 0 creates, 0 blocked.
- Configuration data (6 December 2026): `scripts/Load-DemoData.ps1 -ConfigurationOnly` loaded 6 intakes, 16 checklist rules, 9 eligibility rules, 2 pathways and 8 scoring rules (41 rows; re-run shows 41 skips). Intake dates in A26.
- Text-length fix: 43 new text columns had been created with MaxLength 1 (PowerShell `.length` quirk). Schema script fixed; `scripts/Repair-TextColumnLengths.ps1` repaired them (200 text, 10,000 multiline).

## Next steps
1. Confirm both alternate keys show `EntityKeyIndexStatus` Active.
2. Day 2: `/02-build-model-driven-app` (NCS Admissions Workspace, Prospect 360, Application 360, Document Review) and flows F1 to F3.
3. Personas: implement `-Personas` in `scripts/Load-DemoData.ps1` (Alex, Priya, Sam with engagement events; Alex scores 85, Hot) and the passport mismatch sample.
4. Outstanding: Admissions Officer column security profile and append-only roles; AI Builder document prompt test (A7 unverified); tell the Phase Two owner about the shared tables, that `lead`, `incident` and `ncsau_agentactionlog` were published on 6 December 2026, and ask them to enable auditing on `ncsau_agentactionlog` (A20, A24).

## Environment quirks learned
- **Never test `$obj.length` or `$obj.count` on a parsed JSON object:** PowerShell returns 1 for any scalar. Use `$obj.PSObject.Properties['length']`.
- **GitHub Copilot managed policy blocks MCP servers in VS Code.** Use `scripts/Invoke-Dataverse.ps1` (Web API through Az.Accounts sign-in; read-only unless `-AllowWrite`) and `pac` instead. Metadata queries do not support `startswith`; filter in PowerShell.
- Prompts were migrated by VS Code into **skills** under `.github/skills/`; they run only when the user types the slash command (Copilot cannot invoke them from a message). Claude cannot write to `.github` or `.vscode` remotely; give the user the edit.
- Dataverse returns `0x80071151` when another customisation operation is running; scripts retry. New choices and tables can be briefly invisible after creation; scripts publish and wait.
- **VS Code open tabs overwrite remote edits.** Ask the user to close script tabs without saving before Claude edits a file, and verify after.
- Git: push as `ncsau-julius-belleza` (remote URL includes the username); the personal account `jbelleza2009` has no access.
