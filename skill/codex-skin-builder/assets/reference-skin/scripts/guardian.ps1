[CmdletBinding()]
param(
  [ValidateRange(1024, 65535)][int]$Port = 9348,
  [ValidateRange(2, 30)][int]$PollSeconds = 4,
  [ValidateRange(5, 60)][int]$GraceSeconds = 12
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib.ps1")

Assert-SkinPort $Port
$configPath = Join-Path $script:SkinStateRoot "guardian.json"
$guardianStatePath = Join-Path $script:SkinStateRoot "guardian-state.json"
$guardianLogPath = Join-Path $script:SkinStateRoot "guardian.log"
$startScript = Join-Path $script:SkinScriptDir "start-paimon-starlight-skin.ps1"
$startLockPath = Join-Path $script:SkinStateRoot "start.lock"
$powerShell = Get-WindowsPowerShellPath
$mutex = New-Object Threading.Mutex($false, "Local\CodexPaimonStarlightGuardian")

function Write-GuardianLog {
  param([Parameter(Mandatory = $true)][string]$Message)
  New-Item -ItemType Directory -Path $script:SkinStateRoot -Force | Out-Null
  $line = "{0} {1}" -f [DateTime]::UtcNow.ToString("o"), $Message
  Add-Content -LiteralPath $guardianLogPath -Value $line -Encoding UTF8
}

function Get-GuardianConfig {
  $config = Read-SkinJson $configPath
  if (-not $config -or -not $config.enabled -or -not $config.allowRestart) {
    return $null
  }
  return $config
}

function Test-InjectorHealthy {
  $state = Read-SkinJson (Join-Path $script:SkinStateRoot "state.json")
  if (-not $state -or -not $state.injectorPid -or -not $state.nodePath) {
    return $false
  }
  $process = Get-Process -Id ([int]$state.injectorPid) -ErrorAction SilentlyContinue
  if (-not $process) {
    return $false
  }
  try {
    return Test-SamePath $process.Path ([string]$state.nodePath)
  } catch {
    return $false
  }
}

function Find-AvailableGuardianPort {
  param([Parameter(Mandatory = $true)][int]$PreferredPort)
  if ((Test-SkinTargets $PreferredPort) -or -not (Test-SkinPortInUse $PreferredPort)) {
    return $PreferredPort
  }
  for ($candidate = 9348; $candidate -le 9368; $candidate += 1) {
    if (-not (Test-SkinPortInUse $candidate)) {
      return $candidate
    }
  }
  Throw-SkinError "Guardian could not find an available loopback debugging port."
}

$ownsMutex = $false
try {
  $ownsMutex = $mutex.WaitOne(0, $false)
  if (-not $ownsMutex) {
    exit 0
  }

  $config = Get-GuardianConfig
  if (-not $config) {
    exit 0
  }
  if ($config.port) {
    $Port = [int]$config.port
  }

  New-Item -ItemType Directory -Path $script:SkinStateRoot -Force | Out-Null
  [ordered]@{
    pid = $PID
    startedAt = [DateTime]::UtcNow.ToString("o")
    powerShellPath = $powerShell
    port = $Port
  } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $guardianStatePath -Encoding UTF8
  Write-GuardianLog "Guardian started. Port=$Port"

  $firstUnprotectedAt = $null
  while ($true) {
    try {
      $config = Get-GuardianConfig
      if (-not $config) {
        Write-GuardianLog "Guardian disabled by configuration."
        break
      }
      if ($config.port) {
        $Port = [int]$config.port
      }

      $app = Find-CodexApp -AllowMissing
      $running = if ($app) { @(Get-CodexGuiProcesses $app) } else { @() }
      if ($running.Count -eq 0) {
        $firstUnprotectedAt = $null
        Start-Sleep -Seconds $PollSeconds
        continue
      }

      if (Test-SkinTargets $Port) {
        $firstUnprotectedAt = $null
        if (-not (Test-InjectorHealthy) -and -not (Test-Path -LiteralPath $startLockPath)) {
          Write-GuardianLog "CDP is ready but injector is missing; restarting injector without restarting Codex."
          & $powerShell -NoProfile -ExecutionPolicy Bypass -File $startScript -Port $Port *> $null
          Write-GuardianLog "Injector recovery exit code: $LASTEXITCODE"
        }
        Start-Sleep -Seconds $PollSeconds
        continue
      }

      if ($null -eq $firstUnprotectedAt) {
        $firstUnprotectedAt = [DateTime]::UtcNow
        Write-GuardianLog "Detected Codex without theme; waiting ${GraceSeconds}s before recovery."
      }
      if (([DateTime]::UtcNow - $firstUnprotectedAt).TotalSeconds -lt $GraceSeconds -or
          (Test-Path -LiteralPath $startLockPath)) {
        Start-Sleep -Seconds $PollSeconds
        continue
      }

      $selectedPort = Find-AvailableGuardianPort -PreferredPort $Port
      if ($selectedPort -ne $Port) {
        $Port = $selectedPort
        $config.port = $Port
        $config | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $configPath -Encoding UTF8
        Write-GuardianLog "Preferred port was occupied; switched to $Port."
      }

      Write-GuardianLog "Recovering theme with one authorized Codex restart on port $Port."
      & $powerShell -NoProfile -ExecutionPolicy Bypass -File $startScript -Port $Port -RestartExisting *> $null
      Write-GuardianLog "Recovery exit code: $LASTEXITCODE"
      $firstUnprotectedAt = $null
      Start-Sleep -Seconds 20
    } catch {
      Write-GuardianLog "ERROR: $($_.Exception.Message)"
      $firstUnprotectedAt = $null
      Start-Sleep -Seconds ([Math]::Max(8, $PollSeconds))
    }
  }
} finally {
  $state = Read-SkinJson $guardianStatePath
  if ($state -and $state.pid -eq $PID -and (Test-Path -LiteralPath $guardianStatePath)) {
    Remove-Item -LiteralPath $guardianStatePath -Force -ErrorAction SilentlyContinue
  }
  if ($ownsMutex) {
    $mutex.ReleaseMutex()
  }
  $mutex.Dispose()
}
