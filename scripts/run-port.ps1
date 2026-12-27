[CmdletBinding()]
param(
    [switch]$Wait,
    [switch]$Keyboard,
    [ValidateSet('rov', 'rtv')]
    [string]$RenderTargetPath = 'rov'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$port = Join-Path $repoRoot 'build/port/gridlight.exe'
if (-not (Test-Path -LiteralPath $port)) {
    throw 'Build the Port with scripts/build-port.ps1 first.'
}
$config = Get-Content -Raw -LiteralPath (Join-Path $repoRoot 'local.json') | ConvertFrom-Json
$game = (Get-Item -LiteralPath $config.game.extracted).FullName
if (-not (Test-Path -LiteralPath (Join-Path $game 'default.xex'))) {
    throw 'Run scripts/extract-xbla.ps1 before launching the Port.'
}

# The Port runs from extracted files, so ReXGlue can't see the package's license and
# would report a trial. Pass on what the package grants to every console.
# shortcut: licenses tied to one console or profile count as a trial, extend if a package needs it.
$header = [byte[]]::new(0x32C)
$stream = [IO.File]::OpenRead($config.game.package)
try { $read = $stream.Read($header, 0, $header.Length) } finally { $stream.Dispose() }
if ($read -ne $header.Length) { throw 'game.package in local.json is not an XBLA package.' }
$license = 0
for ($entry = 0x22C; $entry -lt $header.Length; $entry += 16) {
    if ([BitConverter]::ToString($header, $entry, 8) -eq 'FF-FF-FF-FF-FF-FF-FF-FF') {
        $license = $license -bor [Convert]::ToUInt32([BitConverter]::ToString($header, $entry + 8, 4).Replace('-', ''), 16)
    }
}

$boot = (New-Item -ItemType Directory -Path (Join-Path $repoRoot 'build/boot') -Force).FullName
$log = Join-Path $boot ('boot-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.log')
$portArguments = @(
    '--title.game_root', "`"$game`"",
    '--app.user_root', "`"$boot\user`"",
    '--title.update_root', "`"$boot\updates`"",
    '--app.cache_root', "`"$boot\cache`"",
    "--gpu.d3d12.render_target_path=$RenderTargetPath",
    '--app.log_root', "`"$boot`"",
    '--log.file_name', (Split-Path -Leaf $log),
    '--log.level', 'debug',
    '--log.flush_interval', '1',
    "--kernel.license_mask=$license"
)
if ($Keyboard) {
    # Menu navigation only; football controls are mapped at M3.
    $portArguments += @(
        '--hid.mnk_mode=true',
        '--hid.keybind_a=Space',
        '--hid.keybind_b=Backspace',
        '--hid.keybind_dpad_up=Up',
        '--hid.keybind_dpad_down=Down',
        '--hid.keybind_dpad_left=Left',
        '--hid.keybind_dpad_right=Right'
    )
}
Write-Host "Boot log is $log."
$process = Start-Process -FilePath $port -WorkingDirectory (Split-Path -Parent $port) `
    -ArgumentList $portArguments -PassThru -Wait:$Wait
if ($Wait -and $process.ExitCode -ne 0) {
    throw "The Port exited with code $($process.ExitCode). See $log."
}
Write-Host "Port process ID is $($process.Id)."
