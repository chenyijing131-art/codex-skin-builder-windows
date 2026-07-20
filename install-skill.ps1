param(
  [string]$InstallRoot = (Join-Path $env:USERPROFILE ".codex\skills")
)

$ErrorActionPreference = "Stop"
$source = Join-Path $PSScriptRoot "skill\codex-skin-builder"
if (-not (Test-Path -LiteralPath (Join-Path $source "SKILL.md") -PathType Leaf)) {
  throw "Skill source is incomplete: $source"
}

$destination = Join-Path ([IO.Path]::GetFullPath($InstallRoot)) "codex-skin-builder"
New-Item -ItemType Directory -Force -Path $InstallRoot | Out-Null
if (Test-Path -LiteralPath $destination) {
  $backup = "$destination.backup-$(Get-Date -Format yyyyMMdd-HHmmss)"
  Move-Item -LiteralPath $destination -Destination $backup
  Write-Output "Existing skill moved to: $backup"
}
Copy-Item -LiteralPath $source -Destination $destination -Recurse -Force
Write-Output "Installed Codex Skin Builder: $destination"
Write-Output "Open a new Codex task and invoke `$codex-skin-builder."
