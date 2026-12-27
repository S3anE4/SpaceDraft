---
status: accepted
---

# 改為純個人自用發布：優先採用免費未簽章 IPA 側載，保留 TestFlight 內部測試為選配

由於本 App 僅供開發者本人於自己的 iPhone 17 Pro Max 上使用、無公開上架 App Store 需求，我們將主要發佈管線調整為由 GitHub Actions 直接產出未簽章的 `SpaceDraft-Unsigned.ipa`，搭配 Windows 本機 Sideloadly 或 AltStore 免費側載安裝；同時保留 `ios-release.yml` 以便未來若願意付費加入 Apple Developer Program 時無痛升級為 90 天免重簽的 TestFlight 內部測試。

## Considered Options

- **公開上架 App Store**：需每年支付 USD $99、準備隱私權政策網頁與截圖並通過 Apple 人工審核，對純個人自用過度繁瑣。
- **僅支援付費 TestFlight 內部測試**：雖免審核且 90 天有效，但仍需 USD $99/年與憑證管理；對先體驗驗證的個人開發者門檻較高。

## Consequences

- 不需設定任何 GitHub Secrets 也不需購買付費開發者帳號，推送程式碼後即可直接從 GitHub Actions 下載 `.ipa` 安裝到 iPhone 17 Pro Max。
- 免費 Apple ID 側載憑證每 7 天需重新簽章一次（使用 AltStore + Windows 背景 AltServer 可於同 Wi-Fi 下自動續簽）。
