[CmdletBinding()]
param(
  [switch]$NoDialog
)

$ErrorActionPreference = "Stop"
$cleanup = @'
(() => {
  window.__CODEX_PAIMON_STARLIGHT_SKIN_DISABLED__ = true;
  const state = window.__CODEX_PAIMON_STARLIGHT_SKIN_STATE__;
  if (state?.cleanup) return state.cleanup();
  document.documentElement?.classList.remove("codex-paimon-starlight-skin");
  document.documentElement?.style.removeProperty("--paimon-starlight-art");
  document.documentElement?.style.removeProperty("--paimon-starlight-cutout");
  document.getElementById("codex-paimon-starlight-skin-style")?.remove();
  document.getElementById("codex-paimon-starlight-skin-chrome")?.remove();
  return true;
})()
'@
Set-Clipboard -Value $cleanup
$message = @"
派蒙主题清理代码已复制到剪贴板。

当前 Codex 不会重启。请打开“视图 → 开发者工具 → Console”，粘贴并按 Enter。
"@
Write-Host $message
if (-not $NoDialog) {
  Add-Type -AssemblyName PresentationFramework
  [System.Windows.MessageBox]::Show(
    $message,
    "Codex 派蒙星愿主题 - Restore",
    [System.Windows.MessageBoxButton]::OK,
    [System.Windows.MessageBoxImage]::Information
  ) | Out-Null
}
