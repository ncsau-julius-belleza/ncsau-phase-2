---
name: 04-build-flows
description: Specify and build the Power Automate cloud flows
disable-model-invocation: true
---
Using flows F1 to F12 in `docs/DESIGN.md` section 7 (build only the flows named in my request, for example "F1 to F3"). Existing flows on `lead` are listed in `docs/EXISTING_COMPONENTS.md`; do not modify them. If a new flow would overlap with one of them, say so and skip it.

For each new flow:

1. Write `docs/flows/<flow-name>.md` containing: name (prefix `NCS SJ2 -`, or `[MOCK] NCS SJ2 -` for mocked integrations), purpose and requirement IDs, trigger (table, change type, filtering columns, filter expression), step-by-step actions with exact expressions, the connection reference to use (reuse `ncsau_sharedcommondataserviceforapps_ceef5` for Dataverse), environment variables required, and error handling (Try, Catch, and Finally scopes; on failure write to a log or notify the admissions team).
2. If the flow is simple (fewer than about 12 actions, Dataverse and Outlook connectors only), also author the definition JSON in `src/solution/src/Workflows/` following the format of the baseline flows, and add the required entries to the solution so `pac solution pack` includes it. Otherwise provide the designer build steps.
3. Create any environment variables the flows need in the new solution.
4. Tell me how to test each flow with a sample record, and what the expected result is.
5. After the flows are built and turned on, run `pac solution sync` and update `docs/BUILD_LOG.md`.

For F2, F6, F9, and F10, also write the AI Builder prompt text to `src/prompts/<name>.md` with input variables, the JSON output schema, and three test inputs from the sample documents. Label AI output in Dataverse as AI-generated. No flow may write `ncsau_AssessorDecision`, `ncsau_FinalOutcome`, or `ncsau_StaffDecision`.
