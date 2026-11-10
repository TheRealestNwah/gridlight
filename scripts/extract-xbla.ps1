[CmdletBinding()]
param(
    [string]$Config
)

# Unpacks the configured XBLA (STFS) package into a staging folder beside the
# extraction folder, then promotes it, so a failed run never leaves a partial tree.
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $Config) { $Config = Join-Path $repoRoot 'local.json' }
$settings = (Get-Content -Raw -LiteralPath $Config | ConvertFrom-Json).madden
foreach ($name in 'package', 'extracted') {
    if (-not $settings.$name -or -not [IO.Path]::IsPathRooted($settings.$name)) {
        throw "Set an absolute madden.$name path in local.json."
    }
}
$package = (Get-Item -LiteralPath $settings.package).FullName
$target = [IO.Path]::GetFullPath($settings.extracted).TrimEnd('\', '/')
if ($target -eq $repoRoot -or $target.StartsWith("$repoRoot\", [StringComparison]::OrdinalIgnoreCase)) {
    throw 'The extracted Game files must be outside the repository.'
}

$python = (Get-Command python -CommandType Application -ErrorAction Stop).Source
$stfs = Join-Path $repoRoot 'tools/stfs.py'
& $python -B -I $stfs info $package
if ($LASTEXITCODE -ne 0) { throw "The package header could not be read (exit $LASTEXITCODE)." }

$staging = "$target.staging"
if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force }
& $python -B -I $stfs extract $package $staging
if ($LASTEXITCODE -ne 0) { throw "Extraction failed (exit $LASTEXITCODE). The staging folder is $staging." }
if (Test-Path -LiteralPath $target) {
    throw "$target already exists. Remove it to re-extract; the fresh copy is in $staging."
}
Move-Item -LiteralPath $staging -Destination $target
Write-Host "Extracted to $target."
