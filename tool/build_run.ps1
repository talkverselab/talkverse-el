# Talkverse vi — 빌드+설치+자동 git 커밋 스크립트.
# 사용: pwsh tool/build_run.ps1 "변경 요약 한 줄"
# 매 실행마다: 빌드번호 +1 → 릴리스 빌드 → S25 설치 → CHANGELOG 기록 → git 커밋.
param(
  [string]$Summary = "build"
)
$ErrorActionPreference = "Stop"
# 프로젝트 루트 = 이 스크립트(tool/build_run.ps1)의 상위 폴더. OneDrive 경로 하드코딩 제거 → 어디로 옮겨도 동작.
$proj = Split-Path $PSScriptRoot -Parent
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$serial = "R3CY20HDN2K"
Set-Location $proj

# 1) pubspec 빌드번호 +1 (0.1.0+N)
$pubspec = Get-Content "pubspec.yaml" -Raw
if ($pubspec -match 'version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)') {
  $maj, $min, $pat, $bld = $Matches[1], $Matches[2], $Matches[3], [int]$Matches[4]
  $bld++
  $ver = "$maj.$min.$pat+$bld"
  $pubspec = $pubspec -replace 'version:\s*\d+\.\d+\.\d+\+\d+', "version: $ver"
  Set-Content "pubspec.yaml" $pubspec -NoNewline
} else {
  $ver = "unknown"
}
Write-Host "[build] version = $ver"

# 2) analyze (실패해도 빌드는 시도)
$an = (flutter analyze 2>&1 | Out-String)
$anLine = ($an -split "`n" | Where-Object { $_ -match "issues found|No issues" } | Select-Object -First 1).Trim()

# 3) 릴리스 빌드 (arm64 단독 — 에뮬레이터(x86_64)·구형32비트(v7a) 제외해 APK ~절반)
flutter build apk --release --target-platform android-arm64 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Host "[build] BUILD FAILED"; exit 1 }
Write-Host "[build] apk built"

# 4) 설치(연결돼 있으면)
& $adb reconnect offline 2>$null; Start-Sleep -Milliseconds 600
$dev = (& $adb devices) -join " "
$installed = "no-device"
if ($dev -match $serial) {
  & $adb -s $serial install -r "$proj\build\app\outputs\flutter-apk\app-release.apk" 2>&1 | Out-Null
  $installed = if ($LASTEXITCODE -eq 0) { "installed" } else { "install-failed" }
}
Write-Host "[build] $installed"

# 5) CHANGELOG 기록 (시간은 git이 커밋시각 보유; 여기선 빌드번호+요약)
$stamp = (Get-Date).ToString("yyyy-MM-dd HH:mm")
$entry = "- **$ver** ($stamp) — $Summary  [$anLine · $installed]"
$clPath = "$proj\CHANGELOG.md"
if (-not (Test-Path $clPath)) { "# Talkverse vi — 빌드 로그`n" | Set-Content $clPath }
Add-Content $clPath $entry

# 6) git 커밋
git add -A 2>$null
git commit -q -m "build $ver — $Summary

$anLine · $installed
Co-Authored-By: Claude Opus 4.8 (1M context) <noreply@anthropic.com>" 2>$null
Write-Host "[build] committed: build $ver"
git log --oneline -1
