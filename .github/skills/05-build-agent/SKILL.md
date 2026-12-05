---
name: 05-build-agent
description: Build the orchestrator duplicate and specialist agents (Day 5)
disable-model-invocation: true
---
Follow Rule 2 in `.github/copilot-instructions.md`. The existing agent `ncsau_SAMPLEStudentJourneyExperienceAgent` (Student Journey Experience Agent) must not be changed. It has generative orchestration on, model knowledge off, file analysis and semantic search on, empty instructions, and only system topics.

Using `docs/DESIGN.md` section 8, the "Agent handover" sheet in `docs/requirements`, and requirements OR-01, AI-06, HS-02 to HS-09, FR-CTL-001 to FR-CTL-003:

1. **Orchestrator duplicate.** Create `Student Journey Experience Agent_phase2` in `ncsau_NCSStudentJourneyPhase2v2`. If Copilot Studio offers a copy or duplicate function in this tenant, use it; otherwise create a new agent and copy the settings from `bots/.../configuration.json` in the baseline export (generative orchestration on, model knowledge off, file analysis on, semantic search on, content moderation Low). Write its instructions to `src/agent/orchestrator_phase2/instructions.md`: guided journey options (Explore courses, Start or continue an application, Check my status, Talk to an adviser), keep Lead ID and Application ID in global variables, route to specialist agents, and never answer from model knowledge.
2. **Specialist agents**, all new with suffix `_phase2`: Application Intake Agent_phase2 (Agent 2), Document Quality Agent_phase2 (Agent 7), Adviser Handover Agent_phase2 (Agent 5), and the staff-facing Admissions Assessment Agent_phase2 (Agents 3 and 8). For each write `src/agent/<name>/instructions.md` covering purpose, what it may and may not do, privacy rules (no passport numbers, card numbers, or health information in chat; redirect to the secure upload page), and handover triggers from the Backlog "Process details" sheet.
3. Write topic YAML in `src/agent/<name>/topics/` for deterministic topics: Start Application, Continue Application, What's Missing, Application Status, Submit Application, Explain Document Status, Request Adviser. Tools: flows F4, F8, F11 as agent flows; Dataverse read through the Dataverse connector or MCP, filtered to the signed-in contact.
4. Connect the specialist agents to the orchestrator duplicate. If connected-agent orchestration is unreliable in testing, fall back to child agents inside the orchestrator and log the change.
5. Knowledge: How to Apply, Entry Requirements, Key Dates, and Program Finder pages on the NCS College site; `ncsau_program` and `ncsau_intake` tables.
6. Embed the orchestrator duplicate on the new `_phase2` pages only (or `Home_phase2` if a home page embed is required). Do not change the embed on existing pages.
7. Give me the steps to apply this in Copilot Studio and 10 test utterances per agent with expected behaviour, including two that must trigger a handover and one containing a passport number that must be redirected.
8. Record duplicated components in `docs/EXISTING_COMPONENTS.md` and update `docs/BUILD_LOG.md`.
