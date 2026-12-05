# Five-Day Build Plan

One person, five build days, with GitHub Copilot doing the bulk generation. The plan is front-loaded with the data model because every later step depends on it. Each day ends with a demo checkpoint: if the checkpoint fails, fix it before moving on, and use the cut list rather than working late into the next day's scope.

## Day 0 (half day, before the week starts)
- Machine setup (`SETUP.md`), create solution `NCS Student Journey Phase 2 v2`, clone, download the Power Pages site.
- Run `/00-analyse-requirements` to verify `edu_courseapplication` and confirm the design decisions in `docs/DESIGN.md`.

## Day 1: Data model and configuration data
| Task | Prompt | Output |
|---|---|---|
| Generate `src/schema/schema.json` and `scripts/Ensure-DataverseSchema.ps1` | `/01-build-dataverse-schema` | 14 global choices, 10 new tables, new columns on 8 existing tables, alternate keys |
| Dry run, review, run, verify with MCP | same | `EXISTING_COMPONENTS.md` section 8 updated with any skips |
| Load configuration data: program intakes, checklist rules, eligibility rules, pathways, scoring rules (existing programs reused) | `/06-demo-data-and-test` (configuration part only) | Reference data in place |
| Environment variables and Outlook connection reference | manual | |

**Checkpoint:** In the maker portal, open the Application and Checklist Item tables and see the new columns, and open Eligibility Rule and see the seeded Pre-Master's in Technology rules.

## Day 2: Staff workspace and Agent 1
| Task | Prompt | Output |
|---|---|---|
| NCS Admissions Workspace app, Prospect 360, Application 360, Document Review forms, views | `/02-build-model-driven-app` | App and forms |
| Flows F1 to F3 (score, Next Best Action, action recommendation) | `/04-build-flows` (F1 to F3) | Lead scoring live |
| Security roles and column security profile | `/02-build-model-driven-app` | |

**Checkpoint:** Create an engagement event for Alex's lead, see score, band, and drivers update, accept the Next Best Action, and see a follow-up created.

## Day 3: Applicant portal and Agent 2 flows
| Task | Prompt | Output |
|---|---|---|
| New pages Apply, Application (multistep), My Applications, Application Status; How to Apply_phase2 | `/03-build-power-pages` | Portal pages |
| Web role `Applicant_phase2`, table permissions, upload site settings | same | |
| Flows F4, F5, F7, F8, F12 | `/04-build-flows` | Create or resume, checklist, completeness, submit, notifications |

**Checkpoint:** Sign in as Alex, start Pre-Master's in Technology July 2027, leave after step 2, return and resume at step 3, see the checklist with three mandatory items.

## Day 4: Documents, assessment, and pathway
| Task | Prompt | Output |
|---|---|---|
| AI Builder prompt for classification and extraction; flow F6 | `/04-build-flows` (F6) | Document processing |
| Flows F9 and F10, AI prompts for evidence commentary and pathway explanation | `/04-build-flows` (F9, F10) | Assessment and pathway |
| Assessment 360 form and Assessment Review custom page | `/02-build-model-driven-app` (custom page part) | Officer review |

**Checkpoint:** Upload the mismatched passport (Correction Required), replace it (Accepted), upload transcript and English test, submit (APP-000123), see Assessment with Academic Entry Not Met and Bachelor Pathway in AI as the first-ranked pathway, accept it with rationale.

## Day 5: Agents, handover, demo readiness
| Task | Prompt | Output |
|---|---|---|
| Duplicate orchestrator as `_phase2`, build Agents 2, 7, 5 and the staff assessment agent; flow F11 | `/05-build-agent` | Connected agents on the portal |
| Adviser Case 360 form | `/02-build-model-driven-app` | |
| Demo data for three personas, test script, demo script, solution check, export | `/06-demo-data-and-test` | Rehearsed demo |
| Continuation plan (Copilot drafts in parallel, you review) | `/07-continuation-plan` | `docs/CONTINUATION_PLAN.md` |
| Stretch: Agents 4 and 9 with seeded engagement data and a chart | | Only if all checkpoints pass |

**Checkpoint:** Full hero run-through in under 20 minutes using `docs/DEMO_SCRIPT.md`, with a recorded backup.

## Critical path and risks
| Risk | Impact | Mitigation |
|---|---|---|
| AI Builder or Copilot Credits capacity not available | Document extraction cannot run | Check capacity on Day 0; fallback is Copilot Studio file analysis in Agent 7, or pre-extracted JSON loaded by the demo data script |
| Power Pages multistep form and file upload configuration takes longer than planned | Day 3 slips | Fallback is a single-page basic form plus a separate upload page |
| Connected agents behave inconsistently in orchestration | Day 5 slips | Fallback is child agents inside the orchestrator duplicate, or topics in one agent |
| Phase Two team changes the shared application tables during the build week | Broken forms or flows | Agree a change freeze with the Phase Two owner (A20) |

## Cut list (in order, if time runs short)
1. Agents 4 and 9 stretch.
2. Staff-facing assessment agent (the custom page and AI commentary still show the recommendation).
3. Flow F12 notifications (show status on the portal instead).
4. Prospect 360 timeline polish and dashboard charts.
5. Duplicate detection by file hash.
