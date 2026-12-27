---
status: accepted
---

# 在 Windows 開發並以 XcodeGen 搭配 GitHub Actions macOS Runner 自動建置

因為開發主機為 Windows 10（無法原生執行 Xcode），我們不直接手寫與版控 `.xcodeproj/project.pbxproj`，而是以 `project.yml`（XcodeGen）宣告專案結構，並由 GitHub Actions `macos-15` runner 在雲端自動產生 Xcode 專案、執行單元測試、簽章打包 `.ipa` 並推送至 TestFlight / App Store Connect。

## Considered Options

- **直接手寫 `.xcodeproj/project.pbxproj`**：在 Windows 上人工維護極易造成 UUID 與編譯設定損毀，除錯成本高。
- **強制租用雲端 Mac 遠端桌面**：每月固定租金支出且操作延遲高，不利於版本控制與自動化重複打包。

## Consequences

- 所有專案設定（Target、Info.plist 權限、簽章參數、測試目標）集中在可讀性高的 `project.yml`。
- 實機測試需透過 TestFlight 安裝至 iPhone 17 Pro Max，無法直接透過 USB 線在 Windows 上附加 Xcode Debugger。
