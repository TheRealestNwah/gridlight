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
    if (-not [IO.Path]::IsPathRooted($config.game.extracted)) {
        throw 'Set an absolute game.extracted path in local.json.'
    }
    $gameRoot = [IO.Path]::GetFullPath($config.game.extracted).TrimEnd('\', '/')
    if ($gameRoot -eq $repoRoot -or $gameRoot.StartsWith("$repoRoot\", [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The extracted Game files must be outside the repository.'
    }
    $xex = Join-Path $gameRoot 'default.xex'
    if (-not (Test-Path -LiteralPath $xex)) {
        & (Join-Path $PSScriptRoot 'extract-xbla.ps1') -Config $configPath
    }
    # The Source build: the Xbox 360 release without a title update.
    $sourceHashes = [ordered]@{
        'default.xex'    = 'c0d8de33094b97c0395c026b2c6f9e336f306a2f90b9adbe581afeb3b51d7190'
        'Arcadegame.dll' = '7a9c47433914cb628ccd5ba69aef50271e6a8f8e88cd56370c82d4fc35e467ea'
    }
    foreach ($name in $sourceHashes.Keys) {
        $file = Join-Path $gameRoot $name
        if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $sourceHashes[$name]) {
            throw "$file is damaged or from a different build of the game."
        }
    }
    $codegenDirectory = Join-Path $repoRoot 'build/recomp'
    New-Item -ItemType Directory -Path $codegenDirectory -Force | Out-Null
    $manifest = Join-Path $codegenDirectory 'gridlight_manifest.toml'
    $gamePath = ConvertTo-Json -InputObject ($gameRoot.Replace('\', '/')) -Compress
    $xexPath = ConvertTo-Json -InputObject ($xex.Replace('\', '/')) -Compress
    $dllPath = ConvertTo-Json -InputObject ((Join-Path $gameRoot 'Arcadegame.dll').Replace('\', '/')) -Compress
    $hints = ConvertTo-Json -InputObject ((Join-Path $repoRoot 'config/gridlight.toml').Replace('\', '/')) -Compress
    $manifestContents = @"
[project]
name = "gridlight"
sdk_version = "0.15.0"
game_root = $gamePath

[entrypoint]
file_path = $xexPath
out_directory_path = "default"
includes = [$hints]

[[modules]]
guest_path = "arcadegame.dll"
file_path = $dllPath
out_directory_path = "arcadegame"
includes = []
"@
    [IO.File]::WriteAllText($manifest, $manifestContents)
    & (Join-Path $sdk 'bin/rexglue.exe') --log-file (Join-Path $codegenDirectory 'codegen.log') codegen $manifest
    if ($LASTEXITCODE -ne 0) {
        throw "ReXGlue codegen failed (exit $LASTEXITCODE)."
    }
    $generated = Join-Path $codegenDirectory 'default'
}

& cmake -S $repoRoot -B $buildDirectory -G Ninja -DCMAKE_BUILD_TYPE=Release `
    -DCMAKE_CXX_COMPILER=clang++ "-DCMAKE_PREFIX_PATH=$sdk" "-DGRIDLIGHT_GENERATED_DIR=$generated"
if ($LASTEXITCODE -ne 0) {
    throw "CMake configuration failed (exit $LASTEXITCODE)."
}
& cmake --build $buildDirectory --parallel $Jobs
if ($LASTEXITCODE -ne 0) {
    throw "Build failed (exit $LASTEXITCODE)."
}
if (-not $HostOnly) {
    $drivers = & (Join-Path $PSScriptRoot 'build-drivers.ps1') -Jobs $Jobs
    Copy-Item -Path (Join-Path $drivers 'rexgpu-xenos-*.dll') -Destination $buildDirectory
}
