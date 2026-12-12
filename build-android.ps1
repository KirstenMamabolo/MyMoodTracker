# Builds the Android app:
#   release\MyMoodTracker-<version>.apk  - install directly on phones / share as a download
#   release\MyMoodTracker-<version>.aab  - upload to Google Play
#
# Run from PowerShell:  .\build-android.ps1
# The build runs in %USERPROFILE%\mmt-build (outside OneDrive, short path),
# because OneDrive file locking and long paths break Android builds.

# Native tools print warnings on stderr; failures are caught through exit codes instead.
$ErrorActionPreference = 'Continue'
$root = $PSScriptRoot
$mobile = Join-Path $root 'mobile'
$work = Join-Path $env:USERPROFILE 'mmt-build'
$release = Join-Path $root 'release'

if (-not $env:ANDROID_HOME) { $env:ANDROID_HOME = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
# The Android C++ build step fails on Java 24+, so use Java 17 or 21.
# Gradle keeps a Java 17 in its cache; installed JDKs are checked too.
$jdkCandidates = @(
    Get-ChildItem (Join-Path $env:USERPROFILE '.gradle\jdks') -Directory -ErrorAction SilentlyContinue |
        Where-Object Name -match '-(17|21)-'
    Get-ChildItem 'C:\Program Files\Eclipse Adoptium', 'C:\Program Files\Microsoft', 'C:\Program Files\Java' -Directory -ErrorAction SilentlyContinue |
        Where-Object Name -match '^jdk-?(17|21)'
) | Where-Object { Test-Path (Join-Path $_.FullName 'bin\java.exe') }
if ($jdkCandidates) {
    $env:JAVA_HOME = $jdkCandidates[0].FullName
} else {
    Write-Warning 'Java 17 or 21 not found. Install one (e.g. winget install EclipseAdoptium.Temurin.17.JDK) if the build fails.'
}
Write-Host "Using Java: $env:JAVA_HOME"
if (-not (Test-Path (Join-Path $mobile 'credentials\keystore.properties'))) {
    Write-Warning 'mobile\credentials\keystore.properties not found: the app will be signed with the debug key and cannot be published.'
}

# Gradle and Kotlin processes left over from the last build keep files locked.
Get-CimInstance Win32_Process -Filter "Name = 'java.exe'" |
    Where-Object CommandLine -match 'GradleDaemon|KotlinCompileDaemon|kotlin-daemon' |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

Write-Host "Copying app to $work ..."
robocopy $mobile $work /MIR /XD node_modules android ios .expo /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw 'Copying the app failed.' }

Push-Location $work
try {
    Write-Host 'Installing packages ...'
    # Windows' own tar is needed to unpack the on-phone AI engine (Git's tar misreads C:\ paths).
    $env:PATH = "$env:SystemRoot\System32;$env:PATH"
    npm install --no-audit --no-fund
    if ($LASTEXITCODE -ne 0) { throw 'npm install failed.' }
    # npm may skip install scripts; make sure the AI engine's native files are present.
    if (-not (Test-Path 'node_modules\llama.rn\android\src\main\jniLibs\arm64-v8a\librnllama.so')) {
        node node_modules\llama.rn\install\download-native-artifacts.js
        if ($LASTEXITCODE -ne 0) { throw 'Downloading the on-phone AI engine failed.' }
    }

    Write-Host 'Generating the Android project ...'
    npx expo prebuild --platform android --clean --no-install
    if ($LASTEXITCODE -ne 0) { throw 'expo prebuild failed.' }

    Write-Host 'Building (the first build takes 15-30 minutes) ...'
    Push-Location android
    try {
        # 64-bit only: the on-phone AI engine has no 32-bit build (and Google Play needs 64-bit).
        .\gradlew.bat assembleRelease bundleRelease '-PreactNativeArchitectures=arm64-v8a,x86_64'
        if ($LASTEXITCODE -ne 0) { throw 'Gradle build failed.' }
    } finally { Pop-Location }

    # Every native library must exist for every processor type, or the app
    # crashes on some phones (e.g. a library that only ships for arm64).
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $builtApk = Resolve-Path 'android\app\build\outputs\apk\release\app-release.apk'
    $zip = [System.IO.Compression.ZipFile]::OpenRead($builtApk)
    try {
        $libs = $zip.Entries | Where-Object FullName -match '^lib/([^/]+)/([^/]+\.so)$' |
            ForEach-Object { [pscustomobject]@{ Abi = $_.FullName.Split('/')[1]; Name = $_.Name } }
    } finally { $zip.Dispose() }
    $abis = $libs.Abi | Sort-Object -Unique
    # llama.rn (on-phone AI) ships CPU-specific variants per processor type on purpose.
    $missing = foreach ($name in ($libs.Name | Where-Object { $_ -notlike 'librnllama*' } | Sort-Object -Unique)) {
        foreach ($abi in $abis) {
            if (-not ($libs | Where-Object { $_.Abi -eq $abi -and $_.Name -eq $name })) { "$abi/$name" }
        }
    }
    if ($missing) { throw "Native libraries missing from the APK: $($missing -join ', ')" }
    Write-Host "Native libraries OK for: $($abis -join ', ')"

    $version =(Get-Content (Join-Path $work 'app.json') -Raw | ConvertFrom-Json).expo.version
    New-Item -ItemType Directory -Force $release | Out-Null
    $apk = Join-Path $release "MyMoodTracker-$version.apk"
    $aab = Join-Path $release "MyMoodTracker-$version.aab"
    Copy-Item 'android\app\build\outputs\apk\release\app-release.apk' $apk -Force -ErrorAction Stop
    Copy-Item 'android\app\build\outputs\bundle\release\app-release.aab' $aab -Force -ErrorAction Stop
    Write-Host ''
    Write-Host "Done:"
    Write-Host "  $apk"
    Write-Host "  $aab"
} finally { Pop-Location }
