param(
    [Parameter(Mandatory = $true)]
    [string]$Version,

    [int]$BuildNumber = 0,

    [string]$Notes = ""
)

$ErrorActionPreference = "Stop"
$Repo = "chikien-finn/caNhan_appthuchi"
$RootDir = Split-Path -Parent $PSScriptRoot
Set-Location $RootDir

$env:PUB_CACHE = "D:\AppData\PubCache"
$env:GRADLE_USER_HOME = "D:\AppData\Gradle"

# Lấy GitHub Token từ env hoặc file .github_token (đã ignore khỏi git)
$Token = $env:GITHUB_TOKEN
$TokenFile = Join-Path $RootDir ".github_token"
if ([string]::IsNullOrWhiteSpace($Token) -and (Test-Path $TokenFile)) {
    $Token = (Get-Content $TokenFile -Raw).Trim()
}
if ([string]::IsNullOrWhiteSpace($Token)) {
    Write-Host "Chua co GITHUB_TOKEN. Tao Personal Access Token (quyen repo) roi luu vao .github_token hoac `$env:GITHUB_TOKEN." -ForegroundColor Yellow
    exit 1
}

$Headers = @{
    Authorization = "Bearer $Token"
    Accept        = "application/vnd.github+json"
    "User-Agent"  = "SoThuChi-ReleaseScript"
}

# Tự động tăng BuildNumber dựa trên bản release mới nhất trên GitHub
if ($BuildNumber -le 0) {
    try {
        $latestJson = Invoke-RestMethod -Uri "https://github.com/$Repo/releases/latest/download/version.json" -TimeoutSec 8
        $BuildNumber = [int]$latestJson.buildNumber + 1
    } catch {
        $BuildNumber = 10
    }
}

$Tag = if ($Version.StartsWith("v")) { $Version } else { "v$Version" }
$CleanVersion = $Tag.TrimStart("v")
if ([string]::IsNullOrWhiteSpace($Notes)) {
    $Notes = "Phiên bản $CleanVersion (build $BuildNumber)"
}

Write-Host "=== Build So Thu Chi $Tag (build $BuildNumber) ===" -ForegroundColor Cyan
flutter build apk --release --target-platform android-arm64 --no-tree-shake-icons --build-name=$CleanVersion --build-number=$BuildNumber
if ($LASTEXITCODE -ne 0) { exit 1 }

$OutDir = Join-Path $RootDir "release_assets"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$ApkDest = Join-Path $OutDir "SoThuChi-arm64.apk"
Copy-Item (Join-Path $RootDir "build\app\outputs\flutter-apk\app-release.apk") $ApkDest -Force

$VersionObj = @{
    version     = $CleanVersion
    buildNumber = $BuildNumber
    apkUrl      = "https://github.com/$Repo/releases/download/$Tag/SoThuChi-arm64.apk"
    notes       = $Notes
}
$VersionPath = Join-Path $OutDir "version.json"
$VersionJsonText = $VersionObj | ConvertTo-Json
[IO.File]::WriteAllText($VersionPath, $VersionJsonText, [System.Text.UTF8Encoding]::new($false))

Write-Host "=== Tao GitHub Release $Tag ===" -ForegroundColor Cyan
$ReleaseBody = @{
    tag_name   = $Tag
    name       = "Sổ Thu Chi $Tag"
    body       = $Notes
    draft      = $false
    prerelease = $false
} | ConvertTo-Json

$ReleaseResp = Invoke-RestMethod -Method Post -Uri "https://api.github.com/repos/$Repo/releases" -Headers $Headers -Body $ReleaseBody -ContentType "application/json; charset=utf-8"
$UploadBase = $ReleaseResp.upload_url -replace "\{.*\}$", ""
$ApkUploadUrl = "${UploadBase}?name=SoThuChi-arm64.apk"
$JsonUploadUrl = "${UploadBase}?name=version.json"

Write-Host "=== Upload SoThuChi-arm64.apk ===" -ForegroundColor Cyan
curl.exe -fsS -X POST `
    -H "Authorization: Bearer $Token" `
    -H "Content-Type: application/vnd.android.package-archive" `
    --data-binary "@$ApkDest" `
    "$ApkUploadUrl" | Out-Null
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host "=== Upload version.json ===" -ForegroundColor Cyan
curl.exe -fsS -X POST `
    -H "Authorization: Bearer $Token" `
    -H "Content-Type: application/json" `
    --data-binary "@$VersionPath" `
    "$JsonUploadUrl" | Out-Null
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Host "HOAN TAT! Ban $Tag (build $BuildNumber) da len GitHub Releases." -ForegroundColor Green
