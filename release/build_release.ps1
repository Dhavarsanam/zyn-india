# Builds the Play Store bundle (build\app\outputs\bundle\release\app-release.aab).
# Needs: release\release.json (copy release.example.json and fill it in)
#        android\key.properties + the upload keystore (see android\app\build.gradle.kts)
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

if (-not (Test-Path 'release\release.json')) { throw 'Missing release\release.json - copy release\release.example.json and fill it in.' }
if (-not (Test-Path 'android\key.properties')) { throw 'Missing android\key.properties - create the upload keystore first.' }
$cfg = Get-Content 'release\release.json' -Raw | ConvertFrom-Json
$left = $cfg.PSObject.Properties | Where-Object { "$($_.Value)" -match 'REPLACE' -or "$($_.Value)" -eq '' } | ForEach-Object { $_.Name }
if ($left) { throw "Fill these in release\release.json: $($left -join ', ')" }

flutter analyze; if ($LASTEXITCODE) { throw 'flutter analyze failed' }
flutter test; if ($LASTEXITCODE) { throw 'tests failed' }
flutter build appbundle --release --dart-define-from-file=release/release.json --obfuscate --split-debug-info=build/symbols
if ($LASTEXITCODE) { throw 'build failed' }
Write-Host 'Done: build\app\outputs\bundle\release\app-release.aab (keep build\symbols for crash reports)'
