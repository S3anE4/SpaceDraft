# SpaceDraft — iPhone 17 Pro Max 個人自用安裝教學（Windows 10 全流程）

既然這個 App **只給你自己使用、不需要公開上架 App Store**，整體流程會大幅簡化！完全不用寫隱私權政策、不用做上架截圖、也不用等 Apple 人工審核。

這裡提供兩種個人自用方案，**強烈建議先從「方案 A（完全免費 0 元）」開始**，實際在你的 iPhone 17 Pro Max 上玩過滿意後，如果懶得每 7 天自動續簽，再考慮升級「方案 B（付費 TestFlight）」。

---

## 方案比較

| 比較項目 | 方案 A：免費側載（Sideloadly / AltStore）【推薦】 | 方案 B：付費 TestFlight 內部測試（不公開上架） |
| :--- | :--- | :--- |
| **費用** | **NT$ 0（完全免費）** | USD $99 / 年（約 NT$3,200 / 年） |
| **需不需要 Mac？** | 不需要（GitHub Actions 雲端編譯） | 不需要（GitHub Actions 雲端編譯） |
| **需要申請憑證與 Secrets？** | **完全不用！零設定** | 需要申請憑證、描述檔與設定 8 個 GitHub Secrets |
| **安裝方式** | Windows 下載 `.ipa` → Sideloadly / AltStore 裝進手機 | iPhone 打開官方 TestFlight App 一鍵更新 |
| **有效期限** | 7 天（Sideloadly / AltStore 支援同 Wi-Fi **自動續簽**） | 90 天（到期推一版即可再續 90 天） |
| **支援 LiDAR / RoomPlan？** | **100% 完整支援** | **100% 完整支援** |

---

## 方案 A：0 元免費安裝到你的 iPhone 17 Pro Max（最簡單，5 分鐘完成）

### 步驟 1：把本專案推上 GitHub，自動產出 `.ipa`
1. 在 [GitHub](https://github.com/new) 建立一個倉庫（建議先建 **Public** 公開倉庫，macOS 雲端編譯完全免費無額度限制；若選 Private 則使用每月免費額度）。
2. 在 Windows PowerShell 執行（將網址換成你的倉庫網址）：
   ```powershell
   cd D:\Qanp_Qsync\PycharmProjects\iphone_proj
   git add .
   git commit -m "Initial SpaceDraft personal iOS app"
   git remote add origin https://github.com/<你的帳號>/<你的倉庫名>.git
   git push -u origin main
   ```
3. 打開 GitHub 網頁 → 點上方 **Actions** 分頁 → 找到 **`iOS Personal Build (Free Unsigned IPA for Sideloadly / AltStore)`**，等約 3–5 分鐘亮綠燈。
4. 點進剛跑完的那一筆工作流 → 捲到最下方 **Artifacts** 區 → 點擊下載 **`SpaceDraft-Unsigned-IPA`**，解壓縮後就會拿到 **`SpaceDraft-Unsigned.ipa`**！

### 步驟 2：在 Windows 10 安裝 Sideloadly（免費側載工具）
1. 在這台 Windows 10 電腦安裝：
   - **iTunes（傳統非 Microsoft Store 版）** 與 **iCloud（非 Microsoft Store 版）**（Sideloadly 官網頁面內都有提供直接下載連結，用來讓 Windows 辨識 iPhone 17 Pro Max）。
   - 下載並安裝 **[Sideloadly](https://sideloadly.io/)**（Windows 64-bit 版）。
2. 用 USB-C 線將 **iPhone 17 Pro Max** 接到這台 Windows 10 電腦，手機跳出「信任這部電腦？」時點 **信任** 並輸入解鎖密碼。
3. 開啟 **Sideloadly**：
   - **iDevice**：確認已顯示你的 `iPhone 17 Pro Max`
   - **IPA**：把剛才下載的 `SpaceDraft-Unsigned.ipa` 拖曳進去
   - **Apple ID**：輸入你平常用的免費個人 Apple ID（首次會要求輸入密碼與雙重認證 6 碼驗證碼，只用來向 Apple 申請個人免費測試簽章）
   - 勾選進階選項中的 **Automatic refresh**（未來只要手機和電腦在同一個 Wi-Fi 下，Sideloadly 會自動幫你續簽，省去每 7 天重裝的麻煩！）
4. 點擊 **Start**，看到日誌出現 **`Installing: 100% InstallComplete`** 與 **`Done.`** 就代表已經 100% 安裝完成，你的 iPhone 17 Pro Max 桌面會出現 **SpaceDraft** 藍色建築圖示！

### 步驟 3：在 iPhone 17 Pro Max 開啟「開發者模式」與「信任憑證」（僅首次需要）
1. **開啟開發者模式**（iOS 16+ 側載自製 App 必做一次）：
   - 打開 iPhone **設定 → 隱私權與安全性 → 滑到最下方「開發者模式」→ 開啟** → 依提示重開機並確認啟用。
2. **信任自己的免費憑證**：
   - 打開 iPhone **設定 → 一般 → VPN 與裝置管理** → 點一下你自己的 Apple ID → 點 **信任「...」**。
3. 回到桌面點擊 **SpaceDraft** → 允許「相機」權限 → 就可以直接用 iPhone 17 Pro Max 的 LiDAR 開始掃描房間了！

### 實戰排錯：Windows 10 上 Sideloadly 顯示 `<no devices detected>` 怎麼解？
如果插上 iPhone 後 Sideloadly 抓不到裝置，常見原因是 **Windows Update 服務被停用**，導致新版 iTunes 12.13 無法透過 Windows Update 自動抓回 Apple 官方 USB 驅動，Windows 只能把手機當成一般拍照 MTP 裝置（`wpdmtp.inf`）。解法如下（**不需開啟 Windows Update**）：
1. 確認 **iTunes（非 Store 版）** 內的 `AppleMobileDeviceSupport64.msi` 與 **iCloud（非 Store 版）** 內的 `AppleApplicationSupport*.msi`、`iCloud*.msi`、`Bonjour64.msi` 皆已安裝完成（若直接執行 `iCloudSetup.exe` 出現 `1603`，可用 `/extract` 解出內部 `.msi` 再以 `msiexec /i <檔名>.msi /qn /norestart` 逐一安裝）。
2. 到微軟官方 **[Microsoft Update Catalog](https://www.catalog.update.microsoft.com/)** 搜尋 `Apple, Inc. - USBDevice`，下載 **64 位元（`NTamd64`）** 且包含 `PID_12A8` 的 `AppleUsb.inf` 官方 `.cab` 套件並解壓縮。
3. 以系統管理員身分在 PowerShell 執行：
   ```powershell
   pnputil /add-driver "<解壓路徑>\AppleUsb.inf" /install
   Restart-Service -Name "Apple Mobile Device Service" -Force
   pnputil /scan-devices
   ```
4. 裝置管理員出現 **`Apple Mobile Device USB Composite Device`** 與 **`Apple Mobile Device USB Device`**（且 `Apple Mobile Device Service` 與 `Bonjour Service` 皆為 Running）後，按一下 Sideloadly 左下角重新整理即可抓到 iPhone。

> 💡 **備註（AltStore 替代方案）**：如果你更習慣從手機直接管理 App 與自動續簽，也可以用 **[AltStore](https://altstore.io/)**（Windows 裝 AltServer + 手機裝 AltStore），同樣把 GitHub Actions 產出的 `SpaceDraft-Unsigned.ipa` 傳到手機用 AltStore 開啟安裝即可。

---

## 方案 B（選配）：付費 Apple Developer 帳號 + TestFlight 內部測試（90 天免重簽、免接線）

如果你之後想要「完全不接線、不用開電腦續簽、點 TestFlight 就能更新」，可以改走這條路線（依然**不需要**公開上架 App Store，也**不用**過 Apple 審核！）：

### 1. 註冊 Apple Developer Program（USD $99/年）
- 在 iPhone 17 Pro Max 下載官方 **Apple Developer** App → 以「個人（Individual）」身分註冊並付款。
- 記下 [developer.apple.com/account](https://developer.apple.com/account) → Membership details 裡的 10 碼 **Team ID**。

### 2. 建立專屬 Bundle ID 與 App Store Connect 專案殼
1. 到 [Apple Developer — Identifiers](https://developer.apple.com/account/resources/identifiers/list) 新增 App ID（Explicit，例如 `com.<你的英文名>.spacedraft`）。
2. 到 [App Store Connect → 我的 App](https://appstoreconnect.apple.com/apps) 新增一個 iOS App（選剛剛的 Bundle ID，**只建殼即可，完全不用填商品頁、截圖或送審**）。

### 3. 在 Windows 產生簽章憑證與 GitHub Secrets
1. 產生 CSR：
   ```powershell
   cd D:\Qanp_Qsync\PycharmProjects\iphone_proj
   powershell -ExecutionPolicy Bypass -File .\scripts\prepare_ios_signing.ps1 -Step create-csr -Email "你的AppleID@example.com"
   ```
2. 到 Apple Developer 後台下載三個檔案放進 `signing_local\`：
   - **Certificates** → 新增 `Apple Distribution` 上傳 CSR → 下載成 `signing_local\distribution.cer`
   - **Profiles** → 新增 `Distribution -> App Store Connect` → 下載成 `signing_local\profile.mobileprovision`
   - **App Store Connect → 使用者與存取權 → 整合 → App Store Connect API** → 新增金鑰（權限選 App Manager）→ 下載成 `signing_local\AuthKey.p8`（並記下 `Key ID` 與 `Issuer ID`）
3. 轉出 Base64 清單：
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\prepare_ios_signing.ps1 -Step export-secrets
   ```
4. 將清單裡的 8 個值貼到 GitHub 專案 → **Settings → Secrets and variables → Actions**：
   - `APP_BUNDLE_ID`、`APPLE_TEAM_ID`、`BUILD_CERTIFICATE_BASE64`、`P12_PASSWORD`、`BUILD_PROVISION_PROFILE_BASE64`、`ASC_API_KEY_ID`、`ASC_API_ISSUER_ID`、`ASC_API_KEY_BASE64`

### 4. 一鍵推送至 TestFlight 內部測試
1. 到 GitHub → **Actions → `iOS Release (TestFlight / App Store)` → Run workflow**。
2. 完成後到 App Store Connect → 你的 App → **TestFlight → 內部測試**把自己加進群組。
3. 在 iPhone 17 Pro Max 打開 Apple 官方 **TestFlight** App 直接安裝（每次可穩定使用 90 天，完全免 Apple 審核）。
