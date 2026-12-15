param(
    [string]$Godot = "godot",
    [ValidatePattern('^[A-Za-z0-9_-]+$')]
    [string]$Session = (Get-Date -Format "yyyyMMdd-HHmmss"),
    [switch]$VerifyLaunchOnly
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = (Get-Command $Godot -ErrorAction Stop).Source
$oldAppData = $env:APPDATA
$oldPrivate = $env:STARFALL_PRIVATE_PLAYTEST
$privatePath = Join-Path ([System.IO.Path]::GetTempPath()) ("starfall-human-" + $Session)
Push-Location $repo
try {
    $version = (& $exe --version | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or $version -notmatch '^4\.7\.2\.stable') { throw "Use matching Godot 4.7.2 stable console editor." }
    New-Item -ItemType Directory -Force -Path $privatePath | Out-Null
    $env:APPDATA = $privatePath
    $env:STARFALL_PRIVATE_PLAYTEST = '1'
    Write-Host "Private Starfall session: $Session (ordinary profile remains separate)"
    & $exe --headless --path game --editor --import --quit
    if ($LASTEXITCODE -ne 0) { throw "Project import failed." }
    $script = (Resolve-Path tools/manual_private_core_playtest.gd).Path
    if ($VerifyLaunchOnly) {
        & $exe --headless --path game --script $script -- --private-starfall-playtest --verify-launch-only
    } else {
        & $exe --path game --script $script -- --private-starfall-playtest
    }
    if ($LASTEXITCODE -ne 0) { throw "Private Starfall launch exited with code $LASTEXITCODE." }
} finally {
    $env:APPDATA = $oldAppData
    $env:STARFALL_PRIVATE_PLAYTEST = $oldPrivate
    Pop-Location
}
