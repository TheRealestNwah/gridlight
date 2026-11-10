[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$winget = (Get-Command winget.exe -CommandType Application).Source

function Install-WinGetPackage {
    param(
        [Parameter(Mandatory)][string]$Id,
        [string[]]$InstallerArguments = @()
    )

    & $winget install --id $Id --exact --source winget --architecture x64 --no-upgrade `
        --accept-source-agreements --accept-package-agreements @InstallerArguments
    # UPDATE_NOT_APPLICABLE and PACKAGE_ALREADY_INSTALLED both mean no work is needed.
    if ($LASTEXITCODE -notin @(0, 0x8A15002B, 0x8A150061)) {
        throw "WinGet failed to install $Id (exit $LASTEXITCODE)."
    }
}

Install-WinGetPackage LLVM.LLVM
Install-WinGetPackage Kitware.CMake
Install-WinGetPackage Ninja-build.Ninja

$buildToolsId = 'Microsoft.VisualStudio.2022.BuildTools'
$cppWorkload = 'Microsoft.VisualStudio.Workload.VCTools'
$cppToolset = 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64'
$windowsSdk = 'Microsoft.VisualStudio.Component.Windows11SDK.26100'
$vsInstaller = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer'
$vswhere = Join-Path $vsInstaller 'vswhere.exe'
$instanceQuery = @('-products', '*', '-version', '[17.0,)', '-latest', '-property', 'installationPath')
$requiredComponents = @('-requires', $cppWorkload, $cppToolset, $windowsSdk)
$vsArguments = "--passive --norestart --add $cppWorkload --add $cppToolset --add $windowsSdk"

$readyInstance = if (Test-Path -LiteralPath $vswhere) { & $vswhere @instanceQuery @requiredComponents }
if (-not $readyInstance) {
    $instance = if (Test-Path -LiteralPath $vswhere) {
        & $vswhere -products Microsoft.VisualStudio.Product.BuildTools -version '[17.0,18.0)' -latest -property installationPath
    }
    if ($instance) {
        $installer = Join-Path $vsInstaller 'setup.exe'
        $process = Start-Process -FilePath $installer -WindowStyle Hidden -Wait -PassThru `
            -ArgumentList "modify --installPath `"$instance`" $vsArguments"
        if ($process.ExitCode -ne 0) {
            throw "Visual Studio Installer exited with $($process.ExitCode)."
        }
    } else {
        Install-WinGetPackage $buildToolsId -InstallerArguments @('--override', "$vsArguments --wait")
    }
}
$readyInstance = if (Test-Path -LiteralPath $vswhere) { & $vswhere @instanceQuery @requiredComponents }
if (-not $readyInstance) {
    throw 'Visual Studio with the C++ toolset and Windows SDK 26100 could not be verified.'
}
Write-Host "Using Visual Studio C++ tools at $readyInstance."

$localConfig = Join-Path $repoRoot 'local.json'
if (-not (Test-Path -LiteralPath $localConfig)) {
    Copy-Item -LiteralPath (Join-Path $repoRoot 'local.json.example') -Destination $localConfig
    Write-Host "Fill in the package and extraction paths in $localConfig."
}
Write-Host 'Install Python 3.13 if missing; tools/stfs.py extracts the XBLA package.'
Write-Host 'Open a new terminal and follow the PATH verification steps in CLAUDE.md.'
