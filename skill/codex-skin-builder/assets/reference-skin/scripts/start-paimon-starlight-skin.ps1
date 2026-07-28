[CmdletBinding()]
param(
  [ValidateRange(1024, 65535)][int]$Port = 9347,
  [switch]$RestartExisting,
  [string]$AppPath = "",
  [string]$ProfilePath = "",
  [switch]$ForegroundInjector,
  [string]$Screenshot = ""
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib.ps1")

Assert-SkinPort $Port
$node = Find-SkinNode
$app = Find-CodexApp -ExplicitPath $AppPath
$appUserModelId = Get-CodexAppUserModelId -AppPath $app
if ($appUserModelId) {
  Initialize-CodexPackagedActivator
}
$injector = Join-Path $script:SkinScriptDir "injector.mjs"
$statePath = Join-Path $script:SkinStateRoot "state.json"
$stdoutPath = Join-Path $script:SkinStateRoot "injector.log"
$stderrPath = Join-Path $script:SkinStateRoot "injector-error.log"
$activationLog = Join-Path $script:SkinStateRoot "activation.log"
$lockPath = Join-Path $script:SkinStateRoot "start.lock"
$lockOwnerPath = Join-Path $lockPath "owner.json"
New-Item -ItemType Directory -Path $script:SkinStateRoot -Force | Out-Null

function Write-ActivationLog {
  param([Parameter(Mandatory = $true)][string]$Message)
  $line = "{0} {1}" -f [DateTime]::UtcNow.ToString("o"), $Message
  Add-Content -LiteralPath $activationLog -Value $line -Encoding UTF8
}

Write-ActivationLog "Activation requested. Port=$Port RestartExisting=$RestartExisting AppPath=$app AppUserModelId=$appUserModelId"

function Test-ActiveStartLock {
  if (-not (Test-Path -LiteralPath $lockPath -PathType Container)) {
    return $false
  }
  $owner = Read-SkinJson $lockOwnerPath
  if ($owner -and $owner.pid -and $owner.powerShellPath) {
    $ownerProcess = Get-Process -Id ([int]$owner.pid) -ErrorAction SilentlyContinue
    if ($ownerProcess) {
      try {
        $sameExecutable = Test-SamePath $ownerProcess.Path ([string]$owner.powerShellPath)
        $sameStart = $true
        if ($owner.startedAt) {
          $expectedStart = [DateTime]::Parse([string]$owner.startedAt).ToUniversalTime()
          $sameStart = [Math]::Abs(($ownerProcess.StartTime.ToUniversalTime() - $expectedStart).TotalSeconds) -le 3
        }
        if ($sameExecutable -and $sameStart) {
          return $true
        }
      } catch {}
    }
  }
  $lockAgeSeconds = ([DateTime]::UtcNow - (Get-Item -LiteralPath $lockPath).LastWriteTimeUtc).TotalSeconds
  if ($lockAgeSeconds -lt 120) {
    return $true
  }
  Remove-Item -LiteralPath $lockPath -Recurse -Force -ErrorAction Stop
  Write-ActivationLog "Removed stale activation lock. AgeSeconds=$([Math]::Round($lockAgeSeconds))"
  return $false
}

if (Test-ActiveStartLock) {
  Throw-SkinError "另一个启动流程正在运行；请稍后重试。"
}
try {
  New-Item -ItemType Directory -Path $lockPath -ErrorAction Stop | Out-Null
  [ordered]@{
    pid = $PID
    startedAt = (Get-Process -Id $PID).StartTime.ToUniversalTime().ToString("o")
    powerShellPath = Get-WindowsPowerShellPath
  } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $lockOwnerPath -Encoding UTF8
} catch {
  Throw-SkinError "另一个启动流程正在运行；请稍后重试。"
}

try {
  $debugReady = Test-SkinTargets $Port
  if (-not $debugReady -and (Test-SkinPortInUse $Port)) {
    Throw-SkinError "端口 $Port 已被其他程序占用。请使用 -Port 选择其他端口。"
  }

  $running = @(Get-CodexGuiProcesses $app)
  if (-not $debugReady -and $running.Count -gt 0) {
    if (-not $RestartExisting) {
      Throw-SkinError "Codex 正在运行但未开放端口 $Port。请保存工作后重新运行并显式添加 -RestartExisting。"
    }
    Write-Host "正在重新启动 Codex 以启用本机 CDP……"
    Write-ActivationLog "Stopping $($running.Count) ChatGPT processes before relaunch."
    $running | Stop-Process -ErrorAction SilentlyContinue
    $deadline = [DateTime]::UtcNow.AddSeconds(8)
    do {
      Start-Sleep -Milliseconds 200
      $remaining = @(Get-CodexGuiProcesses $app)
    } while ($remaining.Count -gt 0 -and [DateTime]::UtcNow -lt $deadline)
    if ($remaining.Count -gt 0) {
      $remaining | Stop-Process -Force -ErrorAction SilentlyContinue
      Start-Sleep -Milliseconds 500
    }
  }

  if (-not (Test-SkinTargets $Port)) {
    $launchArguments = "--remote-debugging-address=127.0.0.1 --remote-debugging-port=$Port"
    if ($ProfilePath) {
      $fullProfilePath = [IO.Path]::GetFullPath($ProfilePath)
      New-Item -ItemType Directory -Path $fullProfilePath -Force | Out-Null
      $launchArguments += ' --user-data-dir="' + $fullProfilePath.Replace('"', '""') + '"'
    }
    if ($appUserModelId) {
      Write-Host "正在通过 Windows 商店应用激活器启动 Codex……"
      $activatedProcessId = Start-CodexPackagedApp -AppUserModelId $appUserModelId -Arguments $launchArguments
      Write-ActivationLog "Launched packaged Codex via AUMID. ProcessId=$activatedProcessId Arguments=$launchArguments"
    } else {
      Write-Host "正在从 $app 启动 Codex……"
      Write-ActivationLog "Launching unpackaged Codex with loopback CDP arguments."
      Start-Process -FilePath $app -ArgumentList $launchArguments | Out-Null
    }
  }

  if (-not (Wait-SkinTargets -Port $Port -TimeoutSeconds 30)) {
    Throw-SkinError "Codex 未能在 30 秒内开放 CDP 端口 $Port。"
  }

  Stop-SkinInjector -StatePath $statePath

  if ($ForegroundInjector) {
    & $node $injector --watch --port $Port
    exit $LASTEXITCODE
  }

  $nodeArguments = '"' + $injector.Replace('"', '""') + '" --watch --port ' + $Port
  $injectorProcess = Start-Process -FilePath $node -ArgumentList $nodeArguments -WindowStyle Hidden -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath -PassThru
  Start-Sleep -Milliseconds 150
  $injectorProcess.Refresh()

  $state = [ordered]@{
    port = $Port
    injectorPid = $injectorProcess.Id
    injectorStartedAt = $injectorProcess.StartTime.ToUniversalTime().ToString("o")
    nodePath = $node
    appPath = $app
    profilePath = if ($ProfilePath) { [IO.Path]::GetFullPath($ProfilePath) } else { $null }
    skillRoot = $script:SkinPackageRoot
    startedAt = [DateTime]::UtcNow.ToString("o")
  }
  $state | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $statePath -Encoding UTF8

  $verified = $false
  for ($attempt = 0; $attempt -lt 45; $attempt += 1) {
    Start-Sleep -Milliseconds 700
    $verifyArguments = @($injector, "--verify", "--port", "$Port")
    if ($Screenshot) {
      $verifyArguments += @("--screenshot", [IO.Path]::GetFullPath($Screenshot))
    }
    & $node @verifyArguments *> $null
    if ($LASTEXITCODE -eq 0) {
      $verified = $true
      break
    }
  }
  if (-not $verified) {
    Throw-SkinError "皮肤注入器已启动，但自动验证失败。请查看：$stderrPath"
  }
  if ($appUserModelId) {
    $foregroundProcessId = Start-CodexPackagedApp -AppUserModelId $appUserModelId -Arguments ""
    Write-ActivationLog "Foreground activation requested via AUMID. ProcessId=$foregroundProcessId"
  }
  Write-Host "$script:SkinDisplayName 已在端口 $Port 生效。"
  Write-ActivationLog "Activation and verification succeeded."
} catch {
  Write-ActivationLog "ERROR: $($_.Exception.Message)"
  throw
} finally {
  if (Test-Path -LiteralPath $lockPath -PathType Container) {
    $lockOwner = Read-SkinJson $lockOwnerPath
    if ($lockOwner -and [int]$lockOwner.pid -eq $PID) {
      Remove-Item -LiteralPath $lockPath -Recurse -Force -ErrorAction SilentlyContinue
    }
  }
}
