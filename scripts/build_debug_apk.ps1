$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$AppRoot = Join-Path $ProjectRoot "app"
Push-Location $AppRoot
try {
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed" }
    $defines = @()
    if (Test-Path (Join-Path $AppRoot "dart_defines.json")) { $defines += "--dart-define-from-file=dart_defines.json" }
    if ($env:GOOGLE_SERVER_CLIENT_ID) { $defines += "--dart-define=GOOGLE_SERVER_CLIENT_ID=$($env:GOOGLE_SERVER_CLIENT_ID)" }
    if ($env:RELAY_URL) { $defines += "--dart-define=RELAY_URL=$($env:RELAY_URL)" }
    flutter build apk --debug @defines
    if ($LASTEXITCODE -ne 0) { throw "flutter build apk --debug failed" }
    Write-Host "APK: $AppRoot\build\app\outputs\flutter-apk\app-debug.apk"
}
finally {
    Pop-Location
}
