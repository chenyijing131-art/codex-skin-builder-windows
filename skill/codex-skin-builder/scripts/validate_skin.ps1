param(
  [Parameter(Mandatory = $true)][string]$SkinRoot,
  [string]$NodePath
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path -LiteralPath $SkinRoot).Path
$manifestPath = Join-Path $root "skin.json"
if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Missing skin.json: $manifestPath" }

$manifest = [IO.File]::ReadAllText($manifestPath, [Text.Encoding]::UTF8) | ConvertFrom-Json
foreach ($field in @("id", "name", "version", "scripts", "requirements")) {
  if ($null -eq $manifest.$field) { throw "skin.json missing field: $field" }
}

$relativePaths = @($manifest.preview, $manifest.animatedHero)
$relativePaths += @($manifest.scripts.PSObject.Properties.Value)
foreach ($relative in $relativePaths) {
  $candidate = Join-Path $root ([string]$relative)
  if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) { throw "Manifest path missing: $relative" }
}

if (-not $NodePath) {
  $command = Get-Command node -ErrorAction SilentlyContinue
  if ($command) { $NodePath = $command.Source }
}
if (-not $NodePath) {
  $bundled = Join-Path $env:USERPROFILE ".cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe"
  if (Test-Path -LiteralPath $bundled) { $NodePath = $bundled }
}
if (-not $NodePath -or -not (Test-Path -LiteralPath $NodePath)) { throw "Node.js 18+ was not found" }

$jsFiles = Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $_.Extension -in @(".js", ".mjs", ".cjs") }
foreach ($file in $jsFiles) {
  & $NodePath --check $file.FullName
  if ($LASTEXITCODE -ne 0) { throw "JavaScript syntax failed: $($file.FullName)" }
}

$psFiles = Get-ChildItem -LiteralPath $root -Recurse -Filter "*.ps1" -File
foreach ($file in $psFiles) {
  $tokens = $null
  $errors = $null
  [void][Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
  if ($errors.Count) { throw "PowerShell syntax failed: $($file.FullName): $($errors[0].Message)" }
}

$textFiles = Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $_.Extension -in @(".md", ".json", ".yaml", ".yml", ".ps1", ".cmd", ".js", ".mjs", ".cjs", ".css", ".toml") }
$creatorPattern = "C:\\Users\\[^%$]|AppData\\Local\\Temp|WXWork|RWTemp"
$hits = $textFiles | Select-String -Pattern $creatorPattern -ErrorAction SilentlyContinue
if ($hits) { throw "Creator-specific paths found: $($hits[0].Path):$($hits[0].LineNumber)" }

$runtimeText = ($textFiles | Where-Object { $_.Extension -in @(".ps1", ".mjs", ".js") } | ForEach-Object { Get-Content -Raw -Encoding UTF8 $_.FullName }) -join "`n"
if ($runtimeText -notmatch "127\.0\.0\.1") { throw "Loopback CDP binding was not found" }
if ($runtimeText -match "0\.0\.0\.0") { throw "Unsafe wildcard CDP binding found" }
if ($runtimeText -notmatch "avatar-overlay") { throw "Avatar overlay exclusion was not found" }

$css = Get-ChildItem -LiteralPath (Join-Path $root "assets") -Filter "*-skin.css" -File | Select-Object -First 1
if (-not $css) { throw "Theme CSS was not found" }
$cssText = Get-Content -Raw -Encoding UTF8 $css.FullName
if ($cssText -notmatch "pointer-events:\s*none") { throw "Pointer-transparent decorative layer was not found" }

[pscustomobject]@{
  pass = $true
  id = $manifest.id
  version = $manifest.version
  javascriptFiles = $jsFiles.Count
  powershellFiles = $psFiles.Count
  manifestPaths = $relativePaths.Count
  root = $root
} | ConvertTo-Json -Depth 4
