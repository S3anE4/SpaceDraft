# Windows 10 開發環境與日常迭代流程（無 Mac・個人自用方案）

本專案採用「**Windows 本機撰寫程式 ＋ XcodeGen (`project.yml`) ＋ GitHub Actions 雲端 macOS 自動編譯出 `.ipa`**」架構，讓你不需購買 Mac、也不需付費 Apple 開發者帳號，就能持續修改功能並安裝到你的 **iPhone 17 Pro Max** 自用。

---

## 1. 本機已就緒並實測通過的環境與工具

本機（Windows 10 x64）已完成以下全部環境建置並實機驗證通過：

- **Git**：已初始化本機儲存庫並連結遠端倉庫 `https://github.com/S3anE4/SpaceDraft`（`main` 分支，已設定 `core.autocrlf = false` 與 `core.eol = lf` 防止 Windows 換行符影響 macOS 腳本）。
- **Python 3.13**：用來執行本機靜態驗證 (`scripts/validate_project.py`) 與 AppIcon 產生器 (`scripts/generate_app_icon.py`)。
- **VS Code 設定**：已在 `.vscode/extensions.json` 與 `.vscode/settings.json` 配置 Swift 語法高亮與 YAML / GitHub Actions 支援。
- **XcodeGen (`project.yml`)**：取代手寫 `.xcodeproj`，推送到 GitHub 後由雲端 `macos-15` 自動生成合法的 Xcode 專案。
- **iPhone 側載與 Apple 驅動（已實機完成安裝）**：
  - **Sideloadly v0.80**：安裝於 `%LOCALAPPDATA%\Sideloadly\sideloadly.exe`
  - **iTunes 12.13（桌面版）** + **Apple Mobile Device Support** + **iCloud 7.21（桌面版）** + **Bonjour 服務**
  - **微軟官方 64 位元 `AppleUsb.inf` 驅動**：已離線安裝至 DriverStore，不依賴 Windows Update 即可透過 USB 正常辨識 iPhone 17 Pro Max
  - **最新編譯產物位置**：本機 `dist/SpaceDraft-Unsigned.ipa`（`.gitignore` 已排除 `*.ipa` 不進版控）

---

## 2. 兩條自動化雲端編譯工作流

當你把程式碼推上 GitHub 後，會自動跑以下兩條流程：

1. **`iOS Personal Build (Free Unsigned IPA for Sideloadly / AltStore)`**（`.github/workflows/ios-sideload-ipa.yml`）：
   - **完全免費、零 Secret 設定！**
   - 每次 `git push` 自動編譯 Release 版並打包成 **`SpaceDraft-Unsigned.ipa`**，直接從 GitHub Actions 網頁的 **Artifacts** 下載到這台 Windows 電腦，拖進 Sideloadly 即可裝上你的 iPhone 17 Pro Max。
2. **`iOS CI (Build & Test)`**（`.github/workflows/ios-ci.yml`）：
   - 每次 `git push` 自動啟動 iPhone Simulator 執行全部 `SpaceDraftTests` 單元測試，幫你在裝到手機前先抓出 bug。

> 若日後你決定付費加入 Apple Developer Program 改用 TestFlight 內部測試（90 天免續簽），專案也保留了 `.github/workflows/ios-release.yml` 可無痛切換。

---

## 3. 日常在 Windows 修改 → 裝進 iPhone 的 3 步驟

### 步驟 1：本機快速靜態檢查（不到 1 秒）
```powershell
cd D:\Qanp_Qsync\PycharmProjects\iphone_proj
python .\scripts\validate_project.py
```

### 步驟 2：推送程式碼，雲端自動編譯並打包 `.ipa`
```powershell
git add .
git commit -m "調整 2D 設計圖與物件功能"
git push
```

### 步驟 3：下載新 `.ipa` 覆蓋安裝到 iPhone 17 Pro Max
1. 打開 GitHub → **Actions → `iOS Personal Build`** → 下載最新的 `SpaceDraft-Unsigned-IPA` 並解壓出 `.ipa`。
2. 拖進 Windows 的 **Sideloadly** 按 **Start**（資料不會消失，會直接覆蓋升級你手機上的 SpaceDraft）。

完整安裝細節（含首次開啟 iPhone 開發者模式與自動續簽）請見 [docs/APP-STORE-RELEASE-GUIDE.md](./APP-STORE-RELEASE-GUIDE.md)。
