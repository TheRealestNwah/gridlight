[CmdletBinding()]
param(
    [ValidateRange(1, 64)][int]$Jobs = 6
)

# Builds ReXGlue's graphics drivers from source with the fixes in patches/, which no
# ReXGlue release has yet. Outputs the folder that holds them.
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$source = Join-Path $repoRoot 'build/rexglue-src'
$commit = '0a5135fadf3befbf7782a7417cef68c730c5b443'
if (-not (Test-Path -LiteralPath (Join-Path $source '.git'))) {
    & git -c advice.detachedHead=false clone --quiet --config core.autocrlf=false --depth 1 --branch v0.15.0 `
        --recurse-submodules --shallow-submodules --jobs 8 https://github.com/rexglue/rexglue-sdk.git $source | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Downloading the ReXGlue source failed (exit $LASTEXITCODE). Remove $source to retry." }
}
if ((& git -C $source rev-parse HEAD) -ne $commit) {
    throw "$source is not ReXGlue v0.15.0 ($commit)."
}

# Reset and patch only when the patches changed, so unchanged files don't rebuild.
$patches = @(Get-ChildItem (Join-Path $repoRoot 'patches') -Filter '*.patch' | Sort-Object Name)
$wanted = ($patches | Get-FileHash -Algorithm SHA256).Hash -join ' '
$stamp = Join-Path $source 'out/gridlight-patches.txt'
if (-not (Test-Path -LiteralPath $stamp) -or (Get-Content -Raw -LiteralPath $stamp).Trim() -ne $wanted) {
    & git -C $source checkout --quiet -- .
    foreach ($patch in $patches) {
        & git -C $source apply $patch.FullName
        if ($LASTEXITCODE -ne 0) { throw "$($patch.Name) does not apply to ReXGlue v0.15.0." }
    }
    New-Item -ItemType Directory -Path (Split-Path -Parent $stamp) -Force | Out-Null
    [IO.File]::WriteAllText($stamp, $wanted)
}

& (Join-Path $PSScriptRoot 'enter-toolchain.ps1') | Out-Host
Push-Location $source
try {
    if (-not (Test-Path -LiteralPath 'out/build/win-amd64/build.ninja')) {
        & cmake --preset win-amd64 | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "Configuring the ReXGlue drivers failed (exit $LASTEXITCODE)." }
    }
    & cmake --build --preset win-amd64-release --parallel $Jobs --target rexgpu-xenos-d3d12 rexgpu-xenos-vulkan | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Building the ReXGlue drivers failed (exit $LASTEXITCODE)." }
} finally {
    Pop-Location
}
Write-Output (Join-Path $source 'out/win-amd64/Release')
