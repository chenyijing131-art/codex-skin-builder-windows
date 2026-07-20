param(
  [Parameter(Mandatory = $true)][string]$SkinRoot,
  [string]$OutputZip,
  [switch]$SkipValidation
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path -LiteralPath $SkinRoot).Path
$folderName = Split-Path -Leaf $root
if (-not $OutputZip) { $OutputZip = Join-Path (Split-Path -Parent $root) "$folderName.zip" }
$OutputZip = [IO.Path]::GetFullPath($OutputZip)

if (-not $SkipValidation) {
  & (Join-Path $PSScriptRoot "validate_skin.ps1") -SkinRoot $root | Out-Host
}

Compress-Archive -LiteralPath $root -DestinationPath $OutputZip -Force -CompressionLevel Optimal
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::OpenRead($OutputZip)
try {
  $entries = @($archive.Entries)
  $unsafe = @($entries | Where-Object { $_.FullName -match "(^[\\/]|^[A-Za-z]:|(^|[\\/])\.\.([\\/]|$))" })
  if ($unsafe.Count) { throw "Unsafe ZIP entry: $($unsafe[0].FullName)" }
  $roots = @($entries | ForEach-Object { ($_.FullName -split "[\\/]")[0] } | Sort-Object -Unique)
  if ($roots.Count -ne 1 -or $roots[0] -ne $folderName) { throw "ZIP must have one top-level folder named $folderName" }
} finally {
  $archive.Dispose()
}

$hash = Get-FileHash -Algorithm SHA256 -LiteralPath $OutputZip
[pscustomobject]@{
  zip = $OutputZip
  bytes = (Get-Item -LiteralPath $OutputZip).Length
  sha256 = $hash.Hash
  root = $folderName
} | ConvertTo-Json
