<#
.SYNOPSIS
    SpaceDraft Windows 10 開發環境一鍵檢查與初始化腳本
.DESCRIPTION
    檢查 Git、Python、VS Code、GitHub CLI，初始化本地 Git 儲存庫，
    產生 AppIcon（如尚未存在），並執行專案靜態完整性驗證。
#>

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $ProjectRoot

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  SpaceDraft Windows 開發環境初始化" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. 檢查核心工具
$tools = @("git", "python", "code", "gh")
foreach ($t in $tools) {
    $cmd = Get-Command $t -ErrorAction SilentlyContinue
    if ($cmd) {
        Write-Host "[OK]   $t -> $($cmd.Source)" -ForegroundColor Green
    } else {
        if ($t -eq "gh" -or $t -eq "code") {
            Write-Host "[INFO] 尚未安裝 $t（選用，可用 winget 安裝）" -ForegroundColor Yellow
        } else {
            Write-Host "[MISS] 缺少必要工具: $t" -ForegroundColor Red
        }
    }
}

# 2. 確保 AppIcon 存在
$iconPath = Join-Path $ProjectRoot "SpaceDraft\Resources\Assets.xcassets\AppIcon.appiconset\AppIcon.png"
if (-not (Test-Path $iconPath)) {
    Write-Host "`n正在產生 1024x1024 RGB AppIcon..." -ForegroundColor Cyan
    python "$ProjectRoot\scripts\generate_app_icon.py"
}

# 3. 初始化 Git 儲存庫（若尚未初始化）
if (-not (Test-Path (Join-Path $ProjectRoot ".git"))) {
    Write-Host "`n正在初始化 Git 儲存庫 (main 分支)..." -ForegroundColor Cyan
    git init -b main
    git config core.autocrlf false
    git config core.eol lf
    Write-Host "[OK] Git 儲存庫已初始化（已設定 LF 換行以避免 macOS 腳本換行錯誤）" -ForegroundColor Green
} else {
    git config core.autocrlf false
    git config core.eol lf
    Write-Host "[OK] Git 儲存庫已存在，已確認 LF 換行設定" -ForegroundColor Green
}

# 4. 執行靜態驗證
Write-Host "`n正在執行專案靜態驗證..." -ForegroundColor Cyan
python "$ProjectRoot\scripts\validate_project.py"
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

Write-Host "`n環境就緒！接下來請閱讀 docs\WINDOWS-DEV-SETUP.md 與 docs\APP-STORE-RELEASE-GUIDE.md" -ForegroundColor Green
