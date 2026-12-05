# GitHub Copilot Instructions: NCS Student Journey Phase 2 v2

## Role
You are assisting a one-person delivery team: a Principal Consultant for Power Platform and Microsoft Copilot Studio. Optimise for what can be demonstrated within a one-week build. Prefer configuration over custom code. Do not invent requirements.

## Objective
Build a working demo of the MVP hero scenario (Alex: enquiry, application, documents, submission, assessment, alternative pathway, human handover) on top of the existing NCS College solution, and keep the work ready to continue into a full project.

## Environment and solution facts (do not change)
| Item | Value |
|---|---|
| Environment URL | https://ncsaueducationdemo.crm6.dynamics.com/ |
| Target solution (new) | Display name `NCS Student Journey Phase 2 v2`, unique name `ncsau_NCSStudentJourneyPhase2v2` |
| Not this solution | `NCS Student Journey Phase Two` is a different, existing solution. Never add components to it or confuse it with the target |
| Baseline solution (read-only) | `ncsau_EducationStudentEngagement` v1.0.0.0 |
| Publisher | `ncsau`, prefix `ncsau`, choice value prefix `15082` (new choice values start at 150820000; existing 212480000-range values are unchanged) |
| Power Pages site | `NCS College`, https://ncscollege.powerappsportals.com, enhanced data model (v2) |
| Baseline model-driven apps | `ncsau_StudentEngagement`, `ncsau_NCSEducationRecruitmentHub` |
| Baseline Copilot Studio agent | `ncsau_SAMPLEStudentJourneyExperienceAgent` (connectable, generative orchestration, empty instructions) |
| Dataverse connection reference to reuse | `ncsau_sharedcommondataserviceforapps_ceef5` |
| Copilot Studio connection reference to reuse | `ncsau_sharedmicrosoftcopilotstudio_e5a34` |
| Dataverse MCP | Enabled for GitHub Copilot; configured in `.vscode/mcp.json` |

## Sources of truth (read before any build step)
1. `docs/REQUIREMENTS.md`: consolidated requirements with IDs, demo scope, and conflict resolutions.
2. `docs/DESIGN.md`: the agreed data model, flows, UI, and agents. Build exactly this unless the user changes it.
3. `docs/EXISTING_COMPONENTS.md`: what already exists.
4. `docs/ASSUMPTIONS.md` and `docs/BUILD_PLAN.md`.
5. `docs/requirements/*.md`: the converted source files, for detail and citations.

Cite requirement IDs (for example HS-05, FR-DOC-007) in specs, flow descriptions, and commit messages.

## Hard rules

### Rule 1: Skip what exists (Dataverse, flows, apps)
Before creating any table, column, choice, relationship, key, flow, form, view, or app, check whether it already exists (in `docs/EXISTING_COMPONENTS.md`, then in the live environment through the Dataverse MCP server or Web API). If it exists, do not create, recreate, or modify it. Append a row to section 8 of `docs/EXISTING_COMPONENTS.md` with date, type, schema name, where found, difference from the requirement, and decision.

Adding a **new** column, form, or view to an existing table is allowed. Changing an existing column, choice, form, view, flow, or business rule is not.

### Rule 2: Duplicate with `_phase2` (Power Pages and Copilot Studio)
If an existing Power Pages component (web page, page template, web template, content snippet, basic or multistep form, list, web link set, site setting, table permission, web role) or an existing Copilot Studio agent or topic needs to change:
1. Create a duplicate of it.
2. Name the duplicate with the suffix `_phase2` (for example `How to Apply_phase2`, `Header_phase2`, `Student Journey Experience Agent_phase2`). For partial URLs, use `-phase2` because URLs cannot contain underscores in a readable form (for example `/how-to-apply-phase2`).
3. Make changes only in the duplicate. Leave the original untouched.
4. Record original and duplicate in the "Duplicated components" table in `docs/EXISTING_COMPONENTS.md`.

New Power Pages components and new agents created for this project also carry the `_phase2` suffix so they are easy to identify.

### Rule 3: Other rules
- Never delete or alter existing components, including Dynamics 365 Customer Service and `edu_` components, without explicit confirmation in chat.
- Check `edu_courseapplication` in the live environment before creating `ncsau_Application` (design assumption A3).
- All new components go in `ncsau_NCSStudentJourneyPhase2v2`, use prefix `ncsau`, and use PascalCase schema names. Existing tables that gain new columns are added to the new solution without subcomponents, with only the new columns included.
- Reuse existing connection references and global choices. New environment-specific values become environment variables.
- Integrations outside Power Platform are mocked. Prefix mock flows and components with `[MOCK]` and record them in `docs/ASSUMPTIONS.md`.
- Agents recommend; people decide. No flow or agent writes assessor decision, final outcome, or pathway approval columns.
- Scripts that change the environment must check before they write, be safe to re-run, support `-WhatIf`, and log every create and skip.
- Ask before irreversible actions: importing into a shared environment, deleting records, or making the duplicated pages live for anonymous users.
- When a requirement is ambiguous, state the assumption, continue, and add it to `docs/ASSUMPTIONS.md`.

## How each component type is built
| Component | Method |
|---|---|
| Dataverse schema | `scripts/Ensure-DataverseSchema.ps1` driven by `src/schema/schema.json`, Web API with header `MSCRM.SolutionUniqueName: ncsau_NCSStudentJourneyPhase2v2`. MCP for discovery and verification |
| Reference and demo data | `scripts/Load-DemoData.ps1`, idempotent through alternate keys |
| Forms, views, app, custom pages | Spec in `docs/ui/`, built in the maker portal, then `pac solution sync` |
| Cloud flows | Spec in `docs/flows/F<n>-<name>.md`; build in the designer from the spec, or author definition JSON for simple flows and pack |
| Power Pages | `pac pages download --modelVersion 2`, edit in `src/powerpages`, `pac pages upload --modelVersion 2` |
| Copilot Studio | Instructions and topic YAML in `src/agent/<agent>/`, applied in Copilot Studio code view or with the Copilot Studio VS Code extension |

## Working style
- Before each step, list what will be created, duplicated, and skipped.
- After each step, update `docs/BUILD_LOG.md` with the date (DD Month YYYY), what was done, and what remains.
- Use Australian English, metric units, AUD, and dates in DD Month YYYY format. Do not use em dashes.
- Apply the Privacy Act 1988 and the Australian Privacy Principles. Use fictitious demo data only.
