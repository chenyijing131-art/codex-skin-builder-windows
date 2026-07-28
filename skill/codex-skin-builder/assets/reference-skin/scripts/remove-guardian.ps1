[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib.ps1")

$configPath = Join-Path $script:SkinStateRoot "guardian.json"
$guardianStatePath = Join-Path $script:SkinStateRoot "guardian-state.json"
$state = Read-SkinJson $guardianStatePath

if ($state -and $state.pid -and $state.powerShellPath) {
  $process = Get-Process -Id ([int]$state.pid) -ErrorAction SilentlyContinue
  if ($process) {
    try {
      if (Test-SamePath $process.Path ([string]$state.powerShellPath)) {
        Stop-Process -Id $process.Id -ErrorAction SilentlyContinue
        $process.WaitForExit(2000) | Out-Null
      }
    } catch {}
  }
}

$runKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
Remove-ItemProperty -Path $runKey -Name "CodexPaimonStarlightGuardian" -ErrorAction SilentlyContinue
foreach ($path in @($guardianStatePath, $configPath)) {
  if (Test-Path -LiteralPath $path -PathType Leaf) {
    Remove-Item -LiteralPath $path -Force
  }
}
Write-Host "Guardian disabled."
