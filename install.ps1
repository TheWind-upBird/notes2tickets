# notes2tickets installer for Windows PowerShell
$ErrorActionPreference = "Stop"

$SkillName = "notes2tickets"
$TargetRoot = if ($env:CLAUDE_SKILLS_DIR) { $env:CLAUDE_SKILLS_DIR } else { Join-Path $HOME ".claude\skills" }
$Target = Join-Path $TargetRoot $SkillName
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host "-> Installing $SkillName to $Target"

if (Test-Path $Target) {
    $Backup = "$Target.bak.$([int](Get-Date -UFormat %s))"
    Write-Host "   Warning: $Target already exists. Backing up to $Backup"
    Move-Item $Target $Backup
}

New-Item -ItemType Directory -Path $Target -Force | Out-Null

$Items = @(
    "SKILL.md", "README.md", "LICENSE",
    "parsers", "classifiers", "backends", "templates", "workflows", "config", "examples"
)

foreach ($item in $Items) {
    $src = Join-Path $ScriptDir $item
    if (Test-Path $src) {
        Copy-Item $src -Destination $Target -Recurse -Force
    }
}

Write-Host "OK Installed."
Write-Host ""
Write-Host "Try it in Claude Code:"
Write-Host "  > extract action items from this meeting note [paste]"
Write-Host ""
Write-Host "To uninstall:  Remove-Item -Recurse -Force `"$Target`""
