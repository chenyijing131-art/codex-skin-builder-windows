[CmdletBinding()]
param(
  [ValidateRange(1024, 65535)][int]$Port = 9347,
  [string]$Screenshot = "",
  [switch]$Reload
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib.ps1")

Assert-SkinPort $Port
$node = Find-SkinNode
$arguments = @(
  (Join-Path $script:SkinScriptDir "injector.mjs"),
  "--verify",
  "--port",
  "$Port"
)
if ($Screenshot) {
  $arguments += @("--screenshot", [IO.Path]::GetFullPath($Screenshot))
}
if ($Reload) {
  $arguments += "--reload"
}

& $node @arguments
exit $LASTEXITCODE
