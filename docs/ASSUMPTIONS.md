# Assumptions

Each assumption stands until confirmed or overturned. Record the confirmer and date.

| # | Date | Assumption | Reason | Source or requirement | Confirmed by |
|---|---|---|---|---|---|
| A1 | 5 December 2026 | New staff features go in a new model-driven app, NCS Admissions Workspace, so baseline apps stay untouched | Skip-existing rule | Baseline export | |
| A2 | 5 December 2026 | Student pages are added to the existing NCS College Power Pages site. Any existing page, template, or setting that needs a change is duplicated with suffix `_phase2` and only the duplicate is changed | User instruction 5 December 2026 | User | User, 5 December 2026 |
| A3 | 5 December 2026 | Do not extend `edu_courseapplication`; reuse the existing `ncsau_Application` table rather than create a duplicate. Add only required new columns in the target solution after schema reconciliation and approval | Live check found that `edu_courseapplication` is a separate, limited application model and that `ncsau_Application` already exists in the baseline and a different solution | HS-02, AI-01 to AI-08; live environment check | Design v0.2, 5 December 2026 (pending user confirmation) |
| A4 | 5 December 2026 | Dataverse acts as the application platform and student system for the demo | No platform API available | FR register key assumption; C6 | |
| A5 | 5 December 2026 | Rules-based intent scoring is sufficient and is never presented as a conversion probability | Backlog | Backlog Agents sheet row 3 | |
| A6 | 5 December 2026 | Copilot Studio knowledge replaces Azure AI Search; Outlook email replaces Customer Insights - Journeys | One-week build | C4, C5 | |
| A7 | 5 December 2026 | A suitable AI Builder prompt with document input and required capacity are available | 64 AI template records and 160 AI model records exist, including document-related templates and prompt-named models; metadata did not confirm a usable document-input prompt or capacity | FR-DOC-003, FR-DOC-004; live environment check | |
| A8 | 5 December 2026 | Confidence thresholds: 0.85 accept, 0.60 manual review; stored as environment variables | FR-DOC-003 open question | FR register | |
| A9 | 5 December 2026 | Files are stored in a Dataverse file column (10 MB limit); malware scanning is mocked | Simplicity for portal permissions | FR-DOC-001, FR-DOC-002 | |
| A10 | 5 December 2026 | New lead flows run alongside the existing lead flows and check for an open follow-up before creating one | Skip-existing rule | Baseline flows | |
| A11 | 5 December 2026 | The existing orchestrator agent is duplicated as `Student Journey Experience Agent_phase2`; specialist agents are new and also carry the `_phase2` suffix for consistency | User instruction 5 December 2026 | User | User, 5 December 2026 |
| A12 | 5 December 2026 | Power Pages authentication uses the provider already configured on the NCS College site | FR-APP-002 | Baseline site | |
| A13 | 5 December 2026 | Alex is treated as an International applicant type (NZ citizen) for checklist purposes | Sample passport nationality New Zealand | C1 | |
| A14 | 5 December 2026 | Agents 4, 6, and 9 are out of the core build; 4 and 9 are a Day 5 stretch using seeded data | One-week capacity | MVR stages 8 and 9 | |
| A15 | 5 December 2026 | Dataverse MCP is blocked by policy for this check; use `scripts\Invoke-Dataverse.ps1` for read-only GET lookups | User-directed constraint for the environment check | User | User, 5 December 2026 |
| A16 | 5 December 2026 | New option values use prefix 15082. The baseline and the target solution share the same `ncsau` publisher record, whose live option value prefix is 15082 (it was 21248 when the baseline export was taken). Existing 212480000-range values stay as they are | Verified with Invoke-Dataverse.ps1 on 5 December 2026 | Live environment | User, 5 December 2026 |
| A17 | 5 December 2026 | The existing local `ncsau_ApplicationStatus` is used with the mapping in DESIGN.md section 3.2; no second status column is created | Skip-existing rule; avoids two competing statuses | C8 | |
| A18 | 5 December 2026 | Alex's target course is the existing Pre-Master's in Technology (NCS-PMT-101) as NCS College's route into a Master of IT; no Master of IT program record is created, because the required `ncsau_ProgramType` choice has no Master value | Existing catalogue; skip-existing rule | C9 | |
| A19 | 5 December 2026 | Intent scoring uses existing `ncsau_eventtype` values only (section 9 of DESIGN.md); event attendance and email engagement are not scored | No such event types exist | C10 | |
| A20 | 5 December 2026 | The Phase Two team (owner of `NCSStudentJourneyPhaseTwo`) is told that new columns will be added to `ncsau_application`, `ncsau_applicationdocument`, `ncsau_checklistitem`, and `ncsau_programintake`, and no one else changes those tables during the build week | Shared tables in one environment | Environment check | |
| A21 | 5 December 2026 | The existing text columns `ncsau_ProcessingStatus` and `ncsau_Status` are kept in step with the new choice columns by F5, F6, and F7 so Phase Two components still see meaningful values | Compatibility | Environment check | |
