# Build the local Windows launcher. Standalone releases use build_desktop.py.
[CmdletBinding()]
param([switch]$DesktopShortcut)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
$desktop = [Environment]::GetFolderPath('DesktopDirectory')
$godot = Join-Path $desktop 'Godot_v4.7.2-stable_win64_console.exe'
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$source = Join-Path $PSScriptRoot 'Starfall.cs'
$launcher = Join-Path $root 'Starfall.exe'
$icon = Join-Path $root '.godot\Starfall.ico'

if (!(Test-Path -LiteralPath $compiler)) { throw 'Install the Windows .NET Framework 4 compiler.' }
if (!(Test-Path -LiteralPath $godot)) { throw "Missing $godot" }
if (!(Test-Path -LiteralPath (Join-Path $root '.godot\uid_cache.bin'))) {
    & $godot --headless --path $root --import
    if ($LASTEXITCODE) { throw 'Godot import failed.' }
}
& $godot --headless --log-file (Join-Path $root '.godot\launcher-build.log') --path $root --script res://tools/starfall/launcher_icon.gd -- $icon
if ($LASTEXITCODE) { throw 'Icon generation failed.' }
& $compiler /nologo /target:winexe /optimize+ /reference:System.Windows.Forms.dll "/win32icon:$icon" "/out:$launcher" $source
if ($LASTEXITCODE) { throw 'Launcher compilation failed.' }
Write-Output $launcher

if ($DesktopShortcut) {
    $link = Join-Path $desktop 'Starfall.lnk'
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($link)
    if ($shortcut.TargetPath -and $shortcut.TargetPath -ne $launcher) {
        throw "The existing $link belongs to another installation."
    }
    $shortcut.TargetPath = $launcher
    $shortcut.WorkingDirectory = $root
    $shortcut.IconLocation = "$launcher,0"
    $shortcut.Description = 'Play Starfall'
    $shortcut.Save()
    Write-Output $link
}
