# Machine Setup: GitHub Copilot for NCS Student Journey Phase 2 v2

Target: Windows 11 laptop. Allow about 60 minutes.

## 1. Install tools
Run in PowerShell as your normal user:

```powershell
winget install --id Microsoft.VisualStudioCode -e
winget install --id Git.Git -e
winget install --id Microsoft.DotNet.SDK.8 -e
winget install --id Microsoft.PowerShell -e
winget install --id Python.Python.3.12 -e
# Power Platform CLI (pac) as a .NET tool
dotnet tool install --global Microsoft.PowerApps.CLI.Tool
# Converts xlsx, docx, pptx to Markdown so Copilot can read them
pip install "markitdown[all]"
```

Close and reopen the terminal, then confirm with `pac` and `markitdown --help`.

## 2. VS Code extensions
- GitHub Copilot and GitHub Copilot Chat (sign in with the licensed GitHub account)
- Power Platform Tools (`microsoft-IsvExpTools.powerplatform-vscode`)
- Microsoft Copilot Studio (`ms-CopilotStudio.vscode-copilotstudio`), for editing agent topics
- PowerShell, YAML, Markdown All in One

In VS Code settings, enable `chat.promptFiles` so the files in `.github/prompts` appear as slash commands.

## 3. Repository
```powershell
# The kit is already in C:\StudentJourney\SolutionKit
cd C:\StudentJourney\SolutionKit
git init; git add .; git commit -m "Starter kit"
code .
```
Push to a private GitHub or Azure DevOps repository if one is available.

## 4. Requirements (already in the kit)
The six source files are in `docs/requirements/source/`, their Markdown conversions are in `docs/requirements/`, and the sample documents are unzipped in `docs/requirements/sample-documents/`. If a source file changes, re-convert it:

```powershell
markitdown "docs\requirements\source\<file>.xlsx" -o "docs\requirements\<file>.md"
```

## 5. Authenticate pac and create the solution
```powershell
pac auth create --name ncsdemo --environment https://ncsaueducationdemo.crm6.dynamics.com/
pac auth select --name ncsdemo
pac org who

```
Create the solution itself in the maker portal (faster and avoids publisher mismatch). Take care not to open the existing `NCS Student Journey Phase Two` solution: Solutions > New solution > Display name `NCS Student Journey Phase 2 v2`, Name `ncsau_NCSStudentJourneyPhase2v2`, Publisher `ncsau`, Version `1.0.0.0`. Then pull it locally:

```powershell
pac solution clone --name ncsau_NCSStudentJourneyPhase2v2 --outputDirectory src\solution
```

Download the Power Pages site:
```powershell
pac pages list
pac pages download --path src\powerpages --webSiteId <id from list> --modelVersion 2
```

## 6. Connect Copilot to Dataverse (MCP)
1. The **Microsoft GitHub Copilot** MCP client is already allowed for the environment (confirmed 5 December 2026).
2. `.vscode/mcp.json` in this kit already points to `https://ncsaueducationdemo.crm6.dynamics.com/api/mcp`. Open it and select **Start**, then sign in.
3. Open Copilot Chat (Ctrl+Alt+I), select **Agent** mode, and confirm the Dataverse tools are listed.

Note: Dataverse MCP calls from non-Copilot Studio clients consume Copilot Credits. Use it for discovery and verification. Schema changes go through the idempotent script.

## 7. Run the build prompts in order
In Copilot Chat (Agent mode), type `/` and run:

| Prompt | When |
|---|---|
| `/00-analyse-requirements` (environment check) | Day 0 |
| `/01-build-dataverse-schema`, then `/06-demo-data-and-test` with `-ConfigurationOnly` | Day 1 |
| `/02-build-model-driven-app`, `/04-build-flows` F1 to F3 | Day 2 |
| `/03-build-power-pages`, `/04-build-flows` F4, F5, F7, F8, F12 | Day 3 |
| `/04-build-flows` F6, F9, F10, `/02-build-model-driven-app` (custom page) | Day 4 |
| `/05-build-agent`, `/04-build-flows` F11, `/06-demo-data-and-test`, `/07-continuation-plan` | Day 5 |

Full detail and checkpoints are in `docs/BUILD_PLAN.md`.

After each step:
```powershell
pac solution sync --solution-folder src\solution     # pull portal changes into source
git add .; git commit -m "Day N: <step>"
```

## 8. Recommended model
Use the strongest reasoning model available in Copilot Chat for steps 00 and 07, and for writing the schema script. Faster models are fine for repetitive edits.
