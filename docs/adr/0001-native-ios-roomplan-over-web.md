---
status: accepted
---

# 採用原生 iOS App 搭配 Apple RoomPlan，而非 Web/PWA 或雲端影片重建

為了直接存取 iPhone 17 Pro Max 內建的 LiDAR 深度感測器並達到公分級量測與即時物件辨識，我們選擇打造原生 Swift/SwiftUI iOS App 並使用 Apple RoomPlan 框架，而非製作跨平台 Web/PWA 或透過錄影上傳雲端做 AI 推算。

## Considered Options

- **純 Web / PWA（Safari WebXR）**：iOS Safari 不開放 LiDAR 深度感測器與 RoomPlan API，無法達成高精準度空間掃描。
- **事後影片上傳 + 雲端 GPU 重建**：需要持續維運昂貴 GPU 伺服器，精準度遠低於 LiDAR，且無法離線即時操作。
- **混合模式（極簡掃描 App + Web 編輯器）**：仍需開發並上架原生 iOS App，卻額外增加使用者跨平台切換成本與後端同步複雜度。

## Consequences

- 掃描、辨識、2D/3D 渲染與編輯皆在 iPhone 本機離線完成，零伺服器維運成本且具高度隱私保護。
- 空間專案以獨立 JSON 格式儲存，未來若需擴充 Web 檢視器或 App Clip，不需重寫核心資料模型。
