[CmdletBinding()]
param(
  [ValidateRange(1024, 65535)][int]$Port = 9348,
  [switch]$AllowRestart,
  [switch]$StartNow
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib.ps1")

if (-not $AllowRestart) {
  Throw-SkinError "Guardian setup requires explicit -AllowRestart consent."
}
Assert-SkinPort $Port
New-Item -ItemType Directory -Path $script:SkinStateRoot -Force | Out-Null

$guardianPath = Join-Path $script:SkinScriptDir "guardian.ps1"
$guardianStatePath = Join-Path $script:SkinStateRoot "guardian-state.json"
$configPath = Join-Path $script:SkinStateRoot "guardian.json"
$powerShell = Get-WindowsPowerShellPath

$oldState = Read-SkinJson $guardianStatePath
if ($oldState -and $oldState.pid -and $oldState.powerShellPath) {
  $oldProcess = Get-Process -Id ([int]$oldState.pid) -ErrorAction SilentlyContinue
  if ($oldProcess) {
    try {
      if (Test-SamePath $oldProcess.Path ([string]$oldState.powerShellPath)) {
        Stop-Process -Id $oldProcess.Id -ErrorAction SilentlyContinue
        $oldProcess.WaitForExit(2000) | Out-Null
      }
    } catch {}
  }
}

[ordered]@{
  enabled = $true
  allowRestart = $true
  port = $Port
  installedAt = [DateTime]::UtcNow.ToString("o")
} | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $configPath -Encoding UTF8

$runKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$runName = "CodexPaimonStarlightGuardian"
$runValue = '"' + $powerShell + '" -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $guardianPath + '" -Port ' + $Port
New-Item -Path $runKey -Force | Out-Null
New-ItemProperty -Path $runKey -Name $runName -Value $runValue -PropertyType String -Force | Out-Null

if ($StartNow) {
  $arguments = '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $guardianPath + '" -Port ' + $Port
  $process = Start-Process -FilePath $powerShell -ArgumentList $arguments -WindowStyle Hidden -PassThru
  Write-Host "Guardian started. PID=$($process.Id) Port=$Port"
} else {
  Write-Host "Guardian installed for the next Windows sign-in. Port=$Port"
}
