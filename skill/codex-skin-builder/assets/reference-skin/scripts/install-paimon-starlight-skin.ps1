[CmdletBinding()]
param(
  [ValidateRange(1024, 65535)][int]$Port = 9347,
  [switch]$NoShortcuts,
  [switch]$NoCopy,
  [switch]$EnableGuardian,
  [string]$AppPath = ""
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib.ps1")

Assert-SkinPort $Port
$node = Find-SkinNode
$app = Find-CodexApp -ExplicitPath $AppPath -AllowMissing
New-Item -ItemType Directory -Path $script:SkinStateRoot -Force | Out-Null

$activeRoot = $script:SkinPackageRoot
if (-not $NoCopy -and -not (Test-SamePath $script:SkinPackageRoot $script:SkinInstallRoot)) {
  $installParent = Split-Path -Parent $script:SkinInstallRoot
  New-Item -ItemType Directory -Path $installParent -Force | Out-Null
  if (Test-Path -LiteralPath $script:SkinInstallRoot) {
    $safeInstallRoot = Assert-PathWithin -Path $script:SkinInstallRoot -AllowedRoot $installParent
    Remove-Item -LiteralPath $safeInstallRoot -Recurse -Force
  }
  Copy-Item -LiteralPath $script:SkinPackageRoot -Destination $script:SkinInstallRoot -Recurse -Force
  $activeRoot = $script:SkinInstallRoot
  Write-Host "已安装完整主题目录：$activeRoot"
}

Get-ChildItem -LiteralPath (Join-Path $activeRoot "scripts") -Filter "*.ps1" -File |
  Unblock-File -ErrorAction SilentlyContinue

if (-not (Test-Path -LiteralPath $script:SkinConfigPath -PathType Leaf)) {
  Throw-SkinError "未找到 Codex 配置文件：$script:SkinConfigPath"
}
$backupPath = Join-Path $script:SkinStateRoot "config.before-paimon-starlight-skin.toml"
& $node (Join-Path $activeRoot "scripts\theme-config.mjs") install $script:SkinConfigPath $backupPath
if ($LASTEXITCODE -ne 0) {
  Throw-SkinError "写入主题配置失败。"
}

$powerShell = Get-WindowsPowerShellPath
$launcherSource = Join-Path $activeRoot "scripts\launcher.cs"
$launcherPath = Join-Path $activeRoot "scripts\Codex-Paimon-Starlight-Launcher.exe"
$startShortcutName = "$script:SkinDisplayName（启动／修复）"
$restoreShortcutName = "$script:SkinDisplayName（关闭并恢复原版）"
$startMenuDirectory = [Environment]::GetFolderPath([Environment+SpecialFolder]::Programs)
$shortcutNames = @(
  "$startShortcutName.lnk",
  "$restoreShortcutName.lnk"
)

function New-SkinShortcut {
  param(
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][string]$ScriptPath,
    [string]$ExtraArguments = "",
    [switch]$NativeLauncher,
    [string]$Directory = $script:SkinDesktopDir
  )
  New-Item -ItemType Directory -Path $Directory -Force | Out-Null
  $shortcutPath = Join-Path $Directory "$Name.lnk"
  $shell = New-Object -ComObject WScript.Shell
  $shortcut = $shell.CreateShortcut($shortcutPath)
  if ($NativeLauncher) {
    $shortcut.TargetPath = $ScriptPath
    $shortcut.Arguments = $ExtraArguments.Trim()
  } else {
    $shortcut.TargetPath = $powerShell
    $quotedScript = '"' + $ScriptPath.Replace('"', '""') + '"'
    $shortcut.Arguments = "-NoProfile -ExecutionPolicy RemoteSigned -File $quotedScript $ExtraArguments".Trim()
  }
  $shortcut.WorkingDirectory = $activeRoot
  $shortcut.Description = $Name
  if ($app) {
    $shortcut.IconLocation = "$app,0"
  }
  $shortcut.Save()
}

if (-not $NoShortcuts) {
  $compilerCandidates = @(
    (Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"),
    (Join-Path $env:WINDIR "Microsoft.NET\Framework\v4.0.30319\csc.exe")
  )
  $compiler = $compilerCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
  if (-not $compiler) {
    Throw-SkinError "未找到 Windows .NET Framework C# 编译器，无法创建安全的任务栏启动器。"
  }
  if (-not (Test-Path -LiteralPath $launcherSource -PathType Leaf)) {
    Throw-SkinError "未找到任务栏启动器源文件：$launcherSource"
  }
  & $compiler /nologo /target:winexe /optimize+ "/out:$launcherPath" $launcherSource
  if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $launcherPath -PathType Leaf)) {
    Throw-SkinError "编译任务栏启动器失败。"
  }
  @(
    (Join-Path $script:SkinDesktopDir "$script:SkinDisplayName.lnk"),
    (Join-Path $script:SkinDesktopDir "$script:SkinDisplayName - Restore.lnk")
  ) | ForEach-Object {
    if (Test-Path -LiteralPath $_ -PathType Leaf) {
      Remove-Item -LiteralPath $_ -Force
    }
  }
  New-SkinShortcut -Name $startShortcutName -ScriptPath $launcherPath -ExtraArguments "-Port $Port -RestartExisting" -NativeLauncher
  New-SkinShortcut -Name $restoreShortcutName -ScriptPath (Join-Path $activeRoot "scripts\restore-paimon-starlight-skin.ps1") -ExtraArguments "-Port $Port -Confirm"
  New-SkinShortcut -Name $script:SkinDisplayName -ScriptPath $launcherPath -ExtraArguments "-Port $Port -RestartExisting" -NativeLauncher -Directory $startMenuDirectory
}

if ($EnableGuardian) {
  & $powerShell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $activeRoot "scripts\install-guardian.ps1") -Port $Port -AllowRestart
  if ($LASTEXITCODE -ne 0) {
    Throw-SkinError "安装主题守护器失败。"
  }
}

$installMetadata = [ordered]@{
  package = $script:SkinSlug
  installedAt = [DateTime]::UtcNow.ToString("o")
  installRoot = $activeRoot
  appPath = $app
  nodePath = $node
  port = $Port
  shortcuts = $shortcutNames
}
$installMetadata | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $script:SkinStateRoot "install.json") -Encoding UTF8

Write-Host ""
Write-Host "安装完成。"
Write-Host "请保存当前工作后，双击桌面的“$startShortcutName”启用或修复主题。"
Write-Host "商店版会通过 AUMID 激活器重启一次 Codex，并仅在 127.0.0.1:$Port 开放本机调试端口。"
