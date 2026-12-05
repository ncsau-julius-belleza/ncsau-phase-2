---
name: 01-build-dataverse-schema
description: Generate and run the idempotent Dataverse schema script
disable-model-invocation: true
---
Using the data model in `docs/DESIGN.md`:

1. Write `src/schema/schema.json` describing every new table, column, global choice, relationship, and alternate key, plus new columns on existing tables. Include display names, descriptions, data types, max lengths, required levels, and choice values starting at 212480000.

2. Write `scripts/Ensure-DataverseSchema.ps1` (PowerShell 7) that:
   - Authenticates using the current `pac auth` profile or an interactive MSAL token (no secrets in the file).
   - Calls the Dataverse Web API v9.2 at `https://ncsaueducationdemo.crm6.dynamics.com/api/data/v9.2/`.
   - Processes components in dependency order: global choices, tables, columns, relationships, keys.
   - For each component, checks existence first (`EntityDefinitions(LogicalName='...')`, `Attributes(LogicalName='...')`, `GlobalOptionSetDefinitions(Name='...')`, `RelationshipDefinitions(SchemaName='...')`).
   - If it exists: skips it, compares type and key properties with the spec, and appends a row to section 8 of `docs/EXISTING_COMPONENTS.md` noting any difference.
   - If it does not exist: creates it with the header `MSCRM.SolutionUniqueName: ncsau_NCSStudentJourneyPhase2v2`.
   - Supports `-WhatIf` to print the plan without changing anything.
   - Writes a log to `logs/schema-<timestamp>.log` and finishes with a summary of created, skipped, and failed counts.
   - Publishes customisations at the end (`PublishAllXml`).

3. Run the script with `-WhatIf` and show me the plan. Wait for my confirmation before running it for real.

4. After the real run, verify with the Dataverse MCP `describe` tool that each new table and column exists, then run `pac solution sync --solution-folder src/solution` and update `docs/BUILD_LOG.md`.
