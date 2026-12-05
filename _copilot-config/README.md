# Move these files into place (one-time)

Remote tools cannot write to `.github` or `.vscode`, so the GitHub Copilot configuration is staged here. Review the files, then run this in PowerShell from `C:\StudentJourney\SolutionKit`:

```powershell
Copy-Item -Recurse -Force _copilot-config\github .github
Copy-Item -Recurse -Force _copilot-config\vscode .vscode
```

Check that `.github\copilot-instructions.md`, `.github\prompts\` (8 files) and `.vscode\mcp.json` exist, then delete `_copilot-config`.
