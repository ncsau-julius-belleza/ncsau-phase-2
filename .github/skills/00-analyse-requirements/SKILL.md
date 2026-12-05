---
name: 00-analyse-requirements
description: Verify the environment against the design before building (Day 0)
disable-model-invocation: true
---
The requirements analysis and design are already written: `docs/REQUIREMENTS.md`, `docs/GAP_ANALYSIS.md`, `docs/DESIGN.md`, `docs/ASSUMPTIONS.md`, `docs/BUILD_PLAN.md`. Do not rewrite them. Your job is to verify them against the live environment.

Using the Dataverse MCP server:

1. `describe` `edu_courseapplication` and `edu_courseapplicationbusinessprocessflow`. Summarise columns, relationships, and BPF stages. Recommend whether assumption A3 (create `ncsau_Application` rather than extend `edu_courseapplication`) still holds, with reasons.
2. For every new table, column, and global choice in `docs/DESIGN.md` section 3, check whether something with the same or a similar schema name already exists. List matches.
3. Confirm the solution `ncsau_NCSStudentJourneyPhase2v2` exists and is under publisher `ncsau`. Confirm it is not `NCS Student Journey Phase Two`.
4. Query `ncsau_program` and list existing program records (name, code, type, school), so demo data reuses them where possible.
5. Check the event type values used in `ncsau_engagementevent` so `ncsau_ScoringRule` signal types match.
6. Check that AI Builder prompts are available in the environment (search for `msdyn_aitemplate` or `msdyn_aimodel` records of type prompt).

Write the findings to `docs/ENVIRONMENT_CHECK.md`. Update `docs/EXISTING_COMPONENTS.md` and `docs/ASSUMPTIONS.md` where findings change anything. Then list any design changes you recommend and wait for my confirmation. Do not change the environment in this step.
