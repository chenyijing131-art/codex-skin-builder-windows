[CmdletBinding()]
param(
  [ValidateRange(1024, 65535)][int]$Port = 9347,
  [switch]$Uninstall,
  [switch]$RestoreBaseTheme,
  [switch]$Confirm
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib.ps1")

Assert-SkinPort $Port
if ($Confirm) {
  Add-Type -AssemblyName PresentationFramework
  $choice = [System.Windows.MessageBox]::Show(
    "此操作会关闭派蒙皮肤，并停用自动守护。是否继续？",
    "关闭派蒙星愿主题",
    [System.Windows.MessageBoxButton]::YesNo,
    [System.Windows.MessageBoxImage]::Warning
  )
  if ($choice -ne [System.Windows.MessageBoxResult]::Yes) {
    exit 0
  }
}
$node = Find-SkinNode
$removeGuardian = Join-Path $script:SkinScriptDir "remove-guardian.ps1"
if (Test-Path -LiteralPath $removeGuardian -PathType Leaf) {
  & (Get-WindowsPowerShellPath) -NoProfile -ExecutionPolicy Bypass -File $removeGuardian
}
$statePath = Join-Path $script:SkinStateRoot "state.json"
$state = Read-SkinJson $statePath
if ($state -and $state.port) {
  $Port = [int]$state.port
}

Stop-SkinInjector -StatePath $statePath
Start-Sleep -Milliseconds 200

if (Test-SkinTargets $Port) {
  & $node (Join-Path $script:SkinScriptDir "injector.mjs") --remove --port $Port --timeout-ms 3000 *> $null
}
if (Test-Path -LiteralPath $statePath -PathType Leaf) {
  Remove-Item -LiteralPath $statePath -Force
}

if ($RestoreBaseTheme) {
  $backupPath = Join-Path $script:SkinStateRoot "config.before-paimon-starlight-skin.toml"
  & $node (Join-Path $script:SkinScriptDir "theme-config.mjs") restore $script:SkinConfigPath $backupPath
  if ($LASTEXITCODE -ne 0) {
    Throw-SkinError "恢复安装前主题配置失败。"
  }
}

if ($Uninstall) {
  @(
    (Join-Path $script:SkinDesktopDir "$script:SkinDisplayName.lnk"),
    (Join-Path $script:SkinDesktopDir "$script:SkinDisplayName - Restore.lnk"),
    (Join-Path $script:SkinDesktopDir "$script:SkinDisplayName（启动／修复）.lnk"),
    (Join-Path $script:SkinDesktopDir "$script:SkinDisplayName（关闭并恢复原版）.lnk"),
    (Join-Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::Programs)) "$script:SkinDisplayName.lnk")
  ) | ForEach-Object {
    if (Test-Path -LiteralPath $_ -PathType Leaf) {
      Remove-Item -LiteralPath $_ -Force
    }
  }

  $installMetadata = Read-SkinJson (Join-Path $script:SkinStateRoot "install.json")
  $recordedInstallRoot = if ($installMetadata -and $installMetadata.installRoot) {
    [string]$installMetadata.installRoot
  } else {
    $script:SkinInstallRoot
  }
  if (Test-SamePath $recordedInstallRoot $script:SkinInstallRoot) {
    Remove-SkinInstallTree -InstallRoot $script:SkinInstallRoot
  }
}

Write-Host "$script:SkinDisplayName 已从当前 Codex 窗口移除。"
if ($RestoreBaseTheme) {
  Write-Host "安装前的基础主题配置已恢复。"
}
if ($Uninstall) {
  Write-Host "桌面快捷方式与已安装的主题目录已移除。"
}
