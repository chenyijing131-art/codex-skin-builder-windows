Set-StrictMode -Version Latest

$script:SkinSlug = "codex-paimon-starlight-skin"
$script:SkinDisplayName = "Codex 派蒙星愿主题"
$script:SkinScriptDir = $PSScriptRoot
$script:SkinPackageRoot = Split-Path -Parent $PSScriptRoot
$script:SkinUserHome = [Environment]::GetFolderPath("UserProfile")
$script:SkinStateRoot = if ($env:CODEX_PAIMON_STARLIGHT_SKIN_STATE_ROOT) {
  [IO.Path]::GetFullPath($env:CODEX_PAIMON_STARLIGHT_SKIN_STATE_ROOT)
} else {
  Join-Path ([Environment]::GetFolderPath("LocalApplicationData")) "CodexSkin\codex-paimon-starlight-skin"
}
$script:SkinInstallRoot = if ($env:CODEX_PAIMON_STARLIGHT_SKIN_INSTALL_ROOT) {
  [IO.Path]::GetFullPath($env:CODEX_PAIMON_STARLIGHT_SKIN_INSTALL_ROOT)
} else {
  Join-Path $script:SkinUserHome ".codex\skills\codex-paimon-starlight-skin"
}
$script:SkinDesktopDir = if ($env:CODEX_PAIMON_STARLIGHT_SKIN_DESKTOP_DIR) {
  [IO.Path]::GetFullPath($env:CODEX_PAIMON_STARLIGHT_SKIN_DESKTOP_DIR)
} else {
  [Environment]::GetFolderPath("Desktop")
}
$script:SkinConfigPath = if ($env:CODEX_PAIMON_STARLIGHT_SKIN_CONFIG_PATH) {
  [IO.Path]::GetFullPath($env:CODEX_PAIMON_STARLIGHT_SKIN_CONFIG_PATH)
} else {
  Join-Path $script:SkinUserHome ".codex\config.toml"
}

function Throw-SkinError {
  param([Parameter(Mandatory = $true)][string]$Message)
  throw "$script:SkinDisplayName：$Message"
}

function Test-SamePath {
  param(
    [Parameter(Mandatory = $true)][string]$Left,
    [Parameter(Mandatory = $true)][string]$Right
  )
  return [string]::Equals(
    [IO.Path]::GetFullPath($Left).TrimEnd("\"),
    [IO.Path]::GetFullPath($Right).TrimEnd("\"),
    [StringComparison]::OrdinalIgnoreCase
  )
}

function Assert-PathWithin {
  param(
    [Parameter(Mandatory = $true)][string]$Path,
    [Parameter(Mandatory = $true)][string]$AllowedRoot
  )
  $fullPath = [IO.Path]::GetFullPath($Path).TrimEnd("\")
  $fullRoot = [IO.Path]::GetFullPath($AllowedRoot).TrimEnd("\")
  if ([string]::Equals($fullPath, $fullRoot, [StringComparison]::OrdinalIgnoreCase)) {
    Throw-SkinError "拒绝将根目录作为删除目标：$fullPath"
  }
  $prefix = $fullRoot + [IO.Path]::DirectorySeparatorChar
  if (-not $fullPath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
    Throw-SkinError "目标路径超出允许范围：$fullPath"
  }
  return $fullPath
}

function Assert-SkinPort {
  param([Parameter(Mandatory = $true)][int]$Port)
  if ($Port -lt 1024 -or $Port -gt 65535) {
    Throw-SkinError "端口必须在 1024..65535 之间：$Port"
  }
}

function Find-SkinNode {
  $candidates = New-Object System.Collections.Generic.List[string]
  if ($env:CODEX_PAIMON_STARLIGHT_SKIN_NODE) {
    $candidates.Add($env:CODEX_PAIMON_STARLIGHT_SKIN_NODE)
  }
  $command = Get-Command node.exe -ErrorAction SilentlyContinue
  if ($command) {
    $candidates.Add($command.Source)
  }
  $runtimeRoot = Join-Path $script:SkinUserHome ".cache\codex-runtimes"
  Get-ChildItem -LiteralPath $runtimeRoot -Directory -ErrorAction SilentlyContinue |
    ForEach-Object { Join-Path $_.FullName "dependencies\node\bin\node.exe" } |
    Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
    ForEach-Object { Get-Item -LiteralPath $_ } |
    Sort-Object LastWriteTime -Descending |
    ForEach-Object { $candidates.Add($_.FullName) }

  foreach ($candidate in $candidates | Select-Object -Unique) {
    if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) {
      continue
    }
    try {
      $major = [int](& $candidate -p "Number(process.versions.node.split('.')[0])")
      if ($major -ge 18) {
        return [IO.Path]::GetFullPath($candidate)
      }
    } catch {
      continue
    }
  }
  Throw-SkinError "未找到 Node.js 18 或更高版本。可设置 CODEX_PAIMON_STARLIGHT_SKIN_NODE 指向 node.exe。"
}

function Read-SkinJson {
  param([Parameter(Mandatory = $true)][string]$Path)
  if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    return $null
  }
  try {
    return Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
  } catch {
    return $null
  }
}

function Find-CodexApp {
  param(
    [string]$ExplicitPath = "",
    [switch]$AllowMissing
  )
  $candidates = New-Object System.Collections.Generic.List[string]
  if ($ExplicitPath) {
    $candidates.Add($ExplicitPath)
  }
  if ($env:CODEX_PAIMON_STARLIGHT_SKIN_APP_PATH) {
    $candidates.Add($env:CODEX_PAIMON_STARLIGHT_SKIN_APP_PATH)
  }
  $installMetadata = Read-SkinJson (Join-Path $script:SkinStateRoot "install.json")
  if ($installMetadata -and $installMetadata.appPath) {
    $candidates.Add([string]$installMetadata.appPath)
  }
  Get-Process -Name ChatGPT -ErrorAction SilentlyContinue | ForEach-Object {
    try {
      if ($_.Path) {
        $candidates.Add($_.Path)
      }
    } catch {}
  }
  @(
    (Join-Path $env:LOCALAPPDATA "Programs\Codex\ChatGPT.exe"),
    (Join-Path $env:LOCALAPPDATA "Programs\ChatGPT\ChatGPT.exe"),
    (Join-Path $env:ProgramFiles "Codex\ChatGPT.exe"),
    (Join-Path $env:ProgramFiles "ChatGPT\ChatGPT.exe")
  ) | ForEach-Object { if ($_ -and $_.Trim()) { $candidates.Add($_) } }

  try {
    Get-ChildItem -Path "C:\Program Files\WindowsApps\OpenAI.Codex_*\app\ChatGPT.exe" -File -ErrorAction Stop |
      Sort-Object LastWriteTime -Descending |
      ForEach-Object { $candidates.Add($_.FullName) }
  } catch {}

  foreach ($candidate in $candidates | Select-Object -Unique) {
    if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
      return [IO.Path]::GetFullPath($candidate)
    }
  }
  if ($AllowMissing) {
    return $null
  }
  Throw-SkinError "未找到 Windows Codex 主程序 ChatGPT.exe。请保持 Codex 正在运行，或使用 -AppPath 指定路径。"
}

function Get-CodexAppUserModelId {
  param([Parameter(Mandatory = $true)][string]$AppPath)
  $fullPath = [IO.Path]::GetFullPath($AppPath)
  if ($fullPath -notmatch '(?i)\\WindowsApps\\(?<package>[^\\]+)\\') {
    return $null
  }
  $packageFolder = $Matches.package
  if ($packageFolder -notmatch '__(?<publisherId>[A-Za-z0-9]+)$') {
    Throw-SkinError "无法从商店安装目录解析 Publisher ID：$packageFolder"
  }
  $publisherId = $Matches.publisherId
  $packageRoot = Join-Path "C:\Program Files\WindowsApps" $packageFolder
  $manifestPath = Join-Path $packageRoot "AppxManifest.xml"
  if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
    Throw-SkinError "未找到商店应用清单：$manifestPath"
  }
  [xml]$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8
  $identityName = [string]$manifest.Package.Identity.Name
  $applicationId = [string]$manifest.Package.Applications.Application.Id
  if (-not $identityName -or -not $applicationId) {
    Throw-SkinError "商店应用清单缺少 Identity Name 或 Application Id。"
  }
  return "${identityName}_${publisherId}!${applicationId}"
}

function Initialize-CodexPackagedActivator {
  if ("CodexSkin.ApplicationActivation" -as [type]) {
    return
  }
  Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

namespace CodexSkin {
  [Flags]
  public enum ActivateOptions : uint {
    None = 0,
    DesignMode = 1,
    NoErrorUI = 2,
    NoSplashScreen = 4
  }

  [ComImport]
  [Guid("2e941141-7f97-4756-ba1d-9decde894a3d")]
  [InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IApplicationActivationManager {
    [PreserveSig]
    int ActivateApplication(
      [MarshalAs(UnmanagedType.LPWStr)] string appUserModelId,
      [MarshalAs(UnmanagedType.LPWStr)] string arguments,
      ActivateOptions options,
      out uint processId);

    [PreserveSig]
    int ActivateForFile(IntPtr itemArray, [MarshalAs(UnmanagedType.LPWStr)] string verb, out uint processId);

    [PreserveSig]
    int ActivateForProtocol(IntPtr itemArray, out uint processId);
  }

  [ComImport]
  [Guid("45BA127D-10A8-46EA-8AB7-56EA9078943C")]
  class ApplicationActivationManager { }

  public static class ApplicationActivation {
    public static uint Activate(string appUserModelId, string arguments) {
      var manager = (IApplicationActivationManager)new ApplicationActivationManager();
      try {
        uint processId;
        int result = manager.ActivateApplication(appUserModelId, arguments, ActivateOptions.None, out processId);
        Marshal.ThrowExceptionForHR(result);
        return processId;
      } finally {
        Marshal.FinalReleaseComObject(manager);
      }
    }
  }
}
'@
}

function Start-CodexPackagedApp {
  param(
    [Parameter(Mandatory = $true)][string]$AppUserModelId,
    [Parameter(Mandatory = $true)][AllowEmptyString()][string]$Arguments
  )
  Initialize-CodexPackagedActivator
  $activatedProcessId = [CodexSkin.ApplicationActivation]::Activate($AppUserModelId, $Arguments)
  return [int64]$activatedProcessId
}

function Get-CodexGuiProcesses {
  param([Parameter(Mandatory = $true)][string]$AppPath)
  $expected = [IO.Path]::GetFullPath($AppPath)
  $allProcesses = @(Get-Process -Name ChatGPT -ErrorAction SilentlyContinue)
  $matchingProcesses = @($allProcesses | Where-Object {
    try {
      $_.Path -and (Test-SamePath $_.Path $expected)
    } catch {
      $false
    }
  })
  if ($matchingProcesses.Count -eq 0) {
    return @()
  }
  return $allProcesses
}

function Get-SkinTargets {
  param([Parameter(Mandatory = $true)][int]$Port)
  try {
    $response = Invoke-RestMethod -Uri "http://127.0.0.1:$Port/json/list" -TimeoutSec 1 -ErrorAction Stop
    return @($response | Where-Object { $_.type -eq "page" -and ([string]$_.url).StartsWith("app://") })
  } catch {
    return @()
  }
}

function Test-SkinTargets {
  param([Parameter(Mandatory = $true)][int]$Port)
  $targets = @(Get-SkinTargets $Port)
  return $targets.Count -gt 0
}

function Test-SkinPortInUse {
  param([Parameter(Mandatory = $true)][int]$Port)
  $client = New-Object Net.Sockets.TcpClient
  try {
    $task = $client.ConnectAsync("127.0.0.1", $Port)
    if (-not $task.Wait(300)) {
      return $false
    }
    return $client.Connected
  } catch {
    return $false
  } finally {
    $client.Dispose()
  }
}

function Wait-SkinTargets {
  param(
    [Parameter(Mandatory = $true)][int]$Port,
    [int]$TimeoutSeconds = 30
  )
  $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
  while ([DateTime]::UtcNow -lt $deadline) {
    if (Test-SkinTargets $Port) {
      return $true
    }
    Start-Sleep -Milliseconds 300
  }
  return $false
}

function Stop-SkinInjector {
  param([Parameter(Mandatory = $true)][string]$StatePath)
  $state = Read-SkinJson $StatePath
  if (-not $state -or -not $state.injectorPid -or -not $state.nodePath) {
    return
  }
  $process = Get-Process -Id ([int]$state.injectorPid) -ErrorAction SilentlyContinue
  if (-not $process) {
    return
  }
  try {
    if (-not (Test-SamePath $process.Path ([string]$state.nodePath))) {
      Write-Warning "状态文件中的 PID 已被其他程序复用，未终止该进程。"
      return
    }
    if ($state.injectorStartedAt) {
      $expectedStart = [DateTime]::Parse([string]$state.injectorStartedAt).ToUniversalTime()
      $actualStart = $process.StartTime.ToUniversalTime()
      if ([Math]::Abs(($actualStart - $expectedStart).TotalSeconds) -gt 3) {
        Write-Warning "状态文件中的进程启动时间不匹配，未终止该进程。"
        return
      }
    }
    Stop-Process -Id $process.Id -ErrorAction SilentlyContinue
    $process.WaitForExit(2000) | Out-Null
    if (-not $process.HasExited) {
      Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
    }
  } catch {
    Write-Warning "无法安全终止旧的皮肤注入器：$($_.Exception.Message)"
  }
}

function Remove-SkinInstallTree {
  param([Parameter(Mandatory = $true)][string]$InstallRoot)
  $skillsRoot = if ($env:CODEX_PAIMON_STARLIGHT_SKIN_INSTALL_ROOT) {
    Split-Path -Parent ([IO.Path]::GetFullPath($env:CODEX_PAIMON_STARLIGHT_SKIN_INSTALL_ROOT))
  } else {
    Join-Path $script:SkinUserHome ".codex\skills"
  }
  $safeTarget = Assert-PathWithin -Path $InstallRoot -AllowedRoot $skillsRoot
  if (Test-Path -LiteralPath $safeTarget) {
    Remove-Item -LiteralPath $safeTarget -Recurse -Force
  }
}

function Get-WindowsPowerShellPath {
  $systemPowerShell = Join-Path $env:SystemRoot "System32\WindowsPowerShell\v1.0\powershell.exe"
  if (Test-Path -LiteralPath $systemPowerShell -PathType Leaf) {
    return $systemPowerShell
  }
  $command = Get-Command powershell.exe -ErrorAction SilentlyContinue
  if ($command) {
    return $command.Source
  }
  Throw-SkinError "未找到 Windows PowerShell。"
}
