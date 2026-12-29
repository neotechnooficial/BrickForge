# Runs all tests without opening a window. Set GODOT if Godot is not in PATH.
#   $env:GODOT = "E:\path\to\godot.exe"; .\tools\run_tests.ps1
$ErrorActionPreference = "Stop"
$godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
$project = Split-Path $PSScriptRoot -Parent

function Invoke-Godot([string[]]$Arguments) {
    # Godot for Windows is a GUI program, so PowerShell must be told to wait for it.
    $process = Start-Process -FilePath $godot -ArgumentList $Arguments -NoNewWindow -Wait -PassThru
    return $process.ExitCode
}

# Importing first makes sure new scripts are known.
$code = Invoke-Godot @("--headless", "--path", "`"$project`"", "--import")
if ($code -ne 0) { exit $code }
exit (Invoke-Godot @("--headless", "--fixed-fps", "60", "--path", "`"$project`"", "-s", "res://addons/gut/gut_cmdln.gd"))
