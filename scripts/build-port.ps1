[CmdletBinding()]
param(
    [switch]$HostOnly,
    [ValidateRange(1, 64)][int]$Jobs = 6
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$sdk = & (Join-Path $PSScriptRoot 'setup-sdk.ps1')
& (Join-Path $PSScriptRoot 'enter-toolchain.ps1')
$buildDirectory = Join-Path $repoRoot 'build/host'
$generated = ''

if (-not $HostOnly) {
    $buildDirectory = Join-Path $repoRoot 'build/port'
    $configPath = Join-Path $repoRoot 'local.json'
    $config = Get-Content -Raw -LiteralPath $configPath | ConvertFrom-Json
    if (-not [IO.Path]::IsPathRooted($config.madden.extracted)) {
        throw 'Set an absolute madden.extracted path in local.json.'
    }
    $gameRoot = [IO.Path]::GetFullPath($config.madden.extracted).TrimEnd('\', '/')
    if ($gameRoot -eq $repoRoot -or $gameRoot.StartsWith("$repoRoot\", [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The extracted Game files must be outside the repository.'
    }
    $xex = Join-Path $gameRoot 'default.xex'
    if (-not (Test-Path -LiteralPath $xex)) {
        & (Join-Path $PSScriptRoot 'extract-xbla.ps1') -Config $configPath
    }
    # The Source build's XEX hash gets pinned here once M1 confirms the user's dump.
    $codegenDirectory = Join-Path $repoRoot 'build/recomp'
    New-Item -ItemType Directory -Path $codegenDirectory -Force | Out-Null
    $manifest = Join-Path $codegenDirectory 'maddenport_manifest.toml'
    $gamePath = ConvertTo-Json -InputObject ($gameRoot.Replace('\', '/')) -Compress
    $xexPath = ConvertTo-Json -InputObject ($xex.Replace('\', '/')) -Compress
    $hints = ConvertTo-Json -InputObject ((Join-Path $repoRoot 'config/madden.toml').Replace('\', '/')) -Compress
    $manifestContents = @"
[project]
name = "maddenport"
sdk_version = "0.15.0"
game_root = $gamePath

[entrypoint]
file_path = $xexPath
out_directory_path = "default"
includes = [$hints]
"@
    [IO.File]::WriteAllText($manifest, $manifestContents)
    & (Join-Path $sdk 'bin/rexglue.exe') --log-file (Join-Path $codegenDirectory 'codegen.log') codegen $manifest
    if ($LASTEXITCODE -ne 0) {
        throw "ReXGlue codegen failed (exit $LASTEXITCODE)."
    }
    $generated = Join-Path $codegenDirectory 'default'
}

& cmake -S $repoRoot -B $buildDirectory -G Ninja -DCMAKE_BUILD_TYPE=Release `
    -DCMAKE_CXX_COMPILER=clang++ "-DCMAKE_PREFIX_PATH=$sdk" "-DMADDEN_GENERATED_DIR=$generated"
if ($LASTEXITCODE -ne 0) {
    throw "CMake configuration failed (exit $LASTEXITCODE)."
}
& cmake --build $buildDirectory --parallel $Jobs
if ($LASTEXITCODE -ne 0) {
    throw "Build failed (exit $LASTEXITCODE)."
}
