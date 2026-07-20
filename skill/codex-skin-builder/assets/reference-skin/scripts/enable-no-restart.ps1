[CmdletBinding()]
param(
  [switch]$Animated,
  [switch]$NoDialog
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib.ps1")

$node = Find-SkinNode
New-Item -ItemType Directory -Path $script:SkinStateRoot -Force | Out-Null
$payloadPath = Join-Path $script:SkinStateRoot "paimon-no-restart-payload.js"
$arguments = @(
  (Join-Path $script:SkinScriptDir "build-console-payload.mjs"),
  $payloadPath
)
if ($Animated) {
  $arguments += "--animated"
}
& $node @arguments
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $payloadPath -PathType Leaf)) {
  Throw-SkinError "生成当前窗口注入代码失败。"
}

$payload = [IO.File]::ReadAllText($payloadPath, [Text.Encoding]::UTF8)
Set-Clipboard -Value $payload
$mode = if ($Animated) { "动态" } else { "静态稳定" }
$message = @"
派蒙主题代码已复制到剪贴板（$mode 模式）。

当前 Codex 不会重启。请手动完成：
1. 打开“视图”菜单，选择“开发者工具”。
2. 切换到 Console。
3. 粘贴并按 Enter。

如果 Console 阻止粘贴，请按界面提示手动输入 allow pasting，再重新粘贴。
"@
Write-Host $message
if (-not $NoDialog) {
  Add-Type -AssemblyName PresentationFramework
  [System.Windows.MessageBox]::Show(
    $message,
    "Codex 派蒙星愿主题",
    [System.Windows.MessageBoxButton]::OK,
    [System.Windows.MessageBoxImage]::Information
  ) | Out-Null
}
