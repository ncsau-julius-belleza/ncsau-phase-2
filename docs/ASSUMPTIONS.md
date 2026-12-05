# Assumptions

Each assumption stands until confirmed or overturned. Record the confirmer and date.

| # | Date | Assumption | Reason | Source or requirement | Confirmed by |
|---|---|---|---|---|---|
| A1 | 5 December 2026 | New staff features go in a new model-driven app, NCS Admissions Workspace, so baseline apps stay untouched | Skip-existing rule | Baseline export | |
| A2 | 5 December 2026 | Student pages are added to the existing NCS College Power Pages site. Any existing page, template, or setting that needs a change is duplicated with suffix `_phase2` and only the duplicate is changed | User instruction 5 December 2026 | User | User, 5 December 2026 |
| A3 | 5 December 2026 | A new `ncsau_Application` table is created rather than extending `edu_courseapplication`, because that table belongs to another publisher outside both solutions. Step 00 verifies its columns and stages and may reverse this | Ownership and ALM independence | Backlog Agents sheet row 4 names `ncsau_application` | |
| A4 | 5 December 2026 | Dataverse acts as the application platform and student system for the demo | No platform API available | FR register key assumption; C6 | |
| A5 | 5 December 2026 | Rules-based intent scoring is sufficient and is never presented as a conversion probability | Backlog | Backlog Agents sheet row 3 | |
| A6 | 5 December 2026 | Copilot Studio knowledge replaces Azure AI Search; Outlook email replaces Customer Insights - Journeys | One-week build | C4, C5 | |
| A7 | 5 December 2026 | AI Builder prompts with document input are available and the environment has AI Builder or Copilot Credits capacity | Document extraction | FR-DOC-003, FR-DOC-004 | |
| A8 | 5 December 2026 | Confidence thresholds: 0.85 accept, 0.60 manual review; stored as environment variables | FR-DOC-003 open question | FR register | |
| A9 | 5 December 2026 | Files are stored in a Dataverse file column (10 MB limit); malware scanning is mocked | Simplicity for portal permissions | FR-DOC-001, FR-DOC-002 | |
| A10 | 5 December 2026 | New lead flows run alongside the existing lead flows and check for an open follow-up before creating one | Skip-existing rule | Baseline flows | |
| A11 | 5 December 2026 | The existing orchestrator agent is duplicated as `Student Journey Experience Agent_phase2`; specialist agents are new and also carry the `_phase2` suffix for consistency | User instruction 5 December 2026 | User | User, 5 December 2026 |
| A12 | 5 December 2026 | Power Pages authentication uses the provider already configured on the NCS College site | FR-APP-002 | Baseline site | |
| A13 | 5 December 2026 | Alex is treated as an International applicant type (NZ citizen) for checklist purposes | Sample passport nationality New Zealand | C1 | |
| A14 | 5 December 2026 | Agents 4, 6, and 9 are out of the core build; 4 and 9 are a Day 5 stretch using seeded data | One-week capacity | MVR stages 8 and 9 | |
| A15 | 5 December 2026 | The Dataverse MCP client for GitHub Copilot is allowed in the environment | Confirmed by user | User | User, 5 December 2026 |
