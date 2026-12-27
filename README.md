# SpaceDraft — iPhone 17 Pro Max 個人專屬 LiDAR 2D/3D 空間設計圖 App

專為 **iPhone 17 Pro Max**（及具 LiDAR 的 iPhone Pro / iPad Pro，iOS 17.0+）打造的原生 iOS 空間量測與室內設計圖應用程式。透過 Apple 原生 `RoomPlan` 框架即時掃描單房或整戶多房間格局，自動產生精準尺寸的 **2D 平面設計圖** 與流暢的 **3D 空間模型**，並支援辨識家裡物件與事後自由移除、還原、新增與調整配置。

> 本專案已針對「**Windows 10 無 Mac 開發 ＋ 個人自用安裝到 iPhone 17 Pro Max**」最佳化：推送到 GitHub 即可自動產出免付費開發者帳號即可安裝的 `SpaceDraft-Unsigned.ipa`（支援 Sideloadly / AltStore 免費側載），同時也保留 TestFlight 內部測試管線供日後升級。

## 核心功能

- **即時 LiDAR 空間掃描（單房／整戶多房合併）**：採用 iOS 17+ `RoomBuilder` 與 `StructureBuilder`，支援連續掃描多個房間並自動對齊拼接成整戶格局圖。
- **互動式 2D 平面設計圖**：使用 SwiftUI 高效能 `Canvas`（120Hz ProMotion 順暢縮放與平移），自動標註牆面尺寸（cm / m / ft）、門扇開門弧線、窗戶符號、各房間名稱與面積（**坪** / m² / ft²），並可直接拖曳移動家具。
- **流暢 3D 空間模型渲染**：採用 `SceneKit` 柔光渲染，支援「**剖面矮牆**」與「**全高實景**」一鍵切換、自由軌道相機旋轉縮放、點擊選取物件與高辨識度組合幾何家具模型。
- **事後物件增刪與精調**：
  - 自動辨識 Apple RoomPlan 全部 16 種室內家具與家電。
  - 掃描物件移除採「軟刪除」，可隨時於物件清單一鍵還原；亦內建 22 種家具目錄與自訂尺寸方塊供自由新增。
  - 支援 2D 與 3D 雙向即時同步與多步復原（Undo）。
- **多格式專業匯出**：一鍵輸出 **2D 高畫質 PNG**、**2D 設計圖 PDF**、**反映最新物件增刪的 3D USDZ 模型**（支援 iOS QuickLook AR）與 **JSON 結構檔**。
- **內建範例空間（Demo Project）**：無需掃描也能立刻體驗兩房一廳的 2D/3D 編輯與物件增刪功能。

> ✅ **實機驗證狀態**：已完成 GitHub Actions 雲端 `macos-15` 自動編譯、產出 `SpaceDraft-Unsigned.ipa`，並透過 Windows 10 + Sideloadly 成功安裝至 **iPhone 17 Pro Max** 個人自用。

## 專案文件導覽

- 領域詞彙表：[GLOSSARY.md](./GLOSSARY.md)
- 架構決策紀錄：[docs/adr/](./docs/adr/)
- **Windows 10 開發環境與日常編譯流程**：[docs/WINDOWS-DEV-SETUP.md](./docs/WINDOWS-DEV-SETUP.md)
- **iPhone 17 Pro Max 個人自用安裝教學（0 元免費側載 & TestFlight）**：[docs/APP-STORE-RELEASE-GUIDE.md](./docs/APP-STORE-RELEASE-GUIDE.md)

## 目錄結構

```text
├── project.yml                         # XcodeGen 專案定義（雲端 macOS 自動生成 .xcodeproj）
├── SpaceDraft/
│   ├── App/                            # 進入點與建築藍圖配色主題
│   ├── Domain/                         # 純 Swift 領域模型（SpaceProject, Surface, RoomItem, 幾何數學）
│   ├── Scanning/                       # RoomPlan 即時掃描與多房間 StructureBuilder 合併
│   ├── Rendering/
│   │   ├── FloorPlan2D/                # SwiftUI Canvas 2D 設計圖引擎與互動手勢
│   │   └── Scene3D/                    # SceneKit 3D 空間模型建構與互動視圖
│   ├── Persistence/                    # 本機 JSON 儲存庫與範例空間產生器
│   ├── Export/                         # PNG / PDF / USDZ / JSON 匯出服務
│   ├── Views/                          # 首頁、編輯器、物件目錄、屬性精調與匯出面板
│   └── Resources/                      # Info.plist 與 1024x1024 RGB AppIcon
├── SpaceDraftTests/                    # XCTest 單元測試（CI 每次自動執行）
├── .github/workflows/
│   ├── ios-sideload-ipa.yml            # 0 元免費自用：零設定自動產出 SpaceDraft-Unsigned.ipa
│   ├── ios-ci.yml                      # 自動 XcodeGen + 編譯 + 跑單元測試
│   └── ios-release.yml                 # 選配：付費帳號自動推送 TestFlight 內部測試
└── scripts/                            # Windows 本機初始化、驗證、AppIcon 生成與憑證輔助腳本
```
