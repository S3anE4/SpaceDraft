<#
.SYNOPSIS
    Windows 本機 iOS 簽章憑證準備輔助工具（無需 macOS 鑰匙圈）
.DESCRIPTION
    Step 1 (create-csr): 使用本機 OpenSSL 產生私鑰 dist.key 與 CSR 申請檔，供上傳 Apple Developer 申請 Apple Distribution 憑證。
    Step 2 (export-secrets): 將 Apple 下載的 distribution.cer 與私鑰合併為 .p12，並將 .p12 / .mobileprovision / .p8 轉成 Base64 清單供貼入 GitHub Secrets。
.EXAMPLE
    .\scripts\prepare_ios_signing.ps1 -Step create-csr -Email "you@example.com"
    .\scripts\prepare_ios_signing.ps1 -Step export-secrets
#>
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("create-csr", "export-secrets")]
    [string]$Step,

    [string]$Email = "developer@example.com",
    [string]$CommonName = "SpaceDraft Distribution"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$WorkDir = Join-Path $ProjectRoot "signing_local"

function Find-OpenSSL {
    $cmd = Get-Command openssl -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    if ($gitCmd) {
        $gitRoot = Split-Path -Parent (Split-Path -Parent $gitCmd.Source)
        $found = Get-ChildItem -Path $gitRoot -Filter "openssl.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { return $found.FullName }
    }
    throw "找不到 openssl.exe，請先安裝 Git for Windows 或 OpenSSL。"
}

$OpenSSL = Find-OpenSSL
Write-Host "使用 OpenSSL: $OpenSSL" -ForegroundColor Cyan

New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null

# 確保 signing_local 已被排除於 Git 外
$gitignorePath = Join-Path $ProjectRoot ".gitignore"
if (Test-Path $gitignorePath) {
    $gi = Get-Content $gitignorePath -Raw
    if ($gi -notmatch "signing_local/") {
        Add-Content -Path $gitignorePath -Value "`nsigning_local/"
    }
}

if ($Step -eq "create-csr") {
    $keyPath = Join-Path $WorkDir "dist.key"
    $csrPath = Join-Path $WorkDir "CertificateSigningRequest.certSigningRequest"

    if (Test-Path $keyPath) {
        Write-Host "[WARN] $keyPath 已存在，將保留既有私鑰以免舊憑證失效。" -ForegroundColor Yellow
    } else {
        & $OpenSSL genrsa -out $keyPath 2048
        if ($LASTEXITCODE -ne 0) { throw "產生 RSA 私鑰失敗" }
    }

    & $OpenSSL req -new -key $keyPath -out $csrPath -subj "/emailAddress=$Email/CN=$CommonName/C=TW"
    if ($LASTEXITCODE -ne 0) { throw "產生 CSR 失敗" }

    Write-Host "`n[完成] 已產生 CSR 檔案：$csrPath" -ForegroundColor Green
    Write-Host "下一步：" -ForegroundColor Cyan
    Write-Host "1. 前往 Apple Developer -> Certificates -> 新增 Apple Distribution 憑證並上傳上述 CSR"
    Write-Host "2. 下載 distribution.cer 放到 $WorkDir\distribution.cer"
    Write-Host "3. 下載 App Store Provisioning Profile 放到 $WorkDir\profile.mobileprovision"
    Write-Host "4. 下載 App Store Connect API Key 放到 $WorkDir\AuthKey.p8"
    Write-Host "5. 執行：powershell -ExecutionPolicy Bypass -File .\scripts\prepare_ios_signing.ps1 -Step export-secrets"
}
elseif ($Step -eq "export-secrets") {
    $keyPath = Join-Path $WorkDir "dist.key"
    $cerPath = Join-Path $WorkDir "distribution.cer"
    $pemPath = Join-Path $WorkDir "distribution.pem"
    $p12Path = Join-Path $WorkDir "distribution.p12"
    $ppPath = Join-Path $WorkDir "profile.mobileprovision"
    $p8Path = Join-Path $WorkDir "AuthKey.p8"

    foreach ($req in @($keyPath, $cerPath, $ppPath, $p8Path)) {
        if (-not (Test-Path $req)) {
            throw "缺少必要檔案：$req，請確認已依教學下載並放入 signing_local 資料夾。"
        }
    }

    $p12Pass = Read-Host "請輸入自訂的 .p12 保護密碼（稍後填進 GitHub Secret P12_PASSWORD）"
    if ([string]::IsNullOrWhiteSpace($p12Pass)) {
        throw "密碼不可為空"
    }

    # 將 Apple DER 格式 .cer 轉為 PEM
    & $OpenSSL x509 -in $cerPath -inform DER -out $pemPath -outform PEM
    if ($LASTEXITCODE -ne 0) { throw "轉換 distribution.cer 為 PEM 失敗" }

    # 合併為 macOS Keychain 相容的 .p12（使用 -legacy 確保 OpenSSL 3 產出的 P12 能被 macOS security import 讀取）
    & $OpenSSL pkcs12 -export -legacy -inkey $keyPath -in $pemPath -out $p12Path -passout "pass:$p12Pass"
    if ($LASTEXITCODE -ne 0) {
        # OpenSSL 1.1 不支援 -legacy，自動退回標準參數
        & $OpenSSL pkcs12 -export -inkey $keyPath -in $pemPath -out $p12Path -passout "pass:$p12Pass"
        if ($LASTEXITCODE -ne 0) { throw "打包 .p12 失敗" }
    }

    $certB64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($p12Path))
    $ppB64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($ppPath))
    $p8B64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($p8Path))

    $outTxt = Join-Path $WorkDir "github_secrets_checklist.txt"
    $content = @"
=== GitHub Repository Secrets 貼上清單（請勿外洩或提交至 Git）===

[1] P12_PASSWORD
$p12Pass

[2] BUILD_CERTIFICATE_BASE64
$certB64

[3] BUILD_PROVISION_PROFILE_BASE64
$ppB64

[4] ASC_API_KEY_BASE64
$p8B64

（另外請記得手動填入以下 4 個從 Apple 後台複製的值）
[5] APP_BUNDLE_ID        -> 例如 com.yourname.spacedraft
[6] APPLE_TEAM_ID        -> 10 碼 Team ID
[7] ASC_API_KEY_ID       -> 10 碼 API Key ID
[8] ASC_API_ISSUER_ID    -> API Issuer ID (UUID)
"@
    Set-Content -Path $outTxt -Value $content -Encoding UTF8

    Write-Host "`n[完成] 已成功產生 .p12 與 GitHub Secrets 清單！" -ForegroundColor Green
    Write-Host "清單位置：$outTxt" -ForegroundColor Cyan
    Write-Host "提醒：填入 GitHub Secrets 後，請刪除明文的 github_secrets_checklist.txt。" -ForegroundColor Yellow
}
