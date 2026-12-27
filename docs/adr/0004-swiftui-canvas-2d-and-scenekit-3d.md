---
status: accepted
---

# 2D 採用 SwiftUI Canvas，3D 採用 SceneKit 渲染與 USDZ 匯出

我們選擇以 SwiftUI 原生 `Canvas` 繪製互動式 2D 平面設計圖，並以 `SceneKit` 繪製 3D 空間模型與匯出編輯後的 `.usdz`，而非使用 SpriteKit（2D）或 RealityKit（3D）。

## Considered Options

- **SpriteKit（2D）**：需要透過 `SpriteView` 橋接節點樹與 SwiftUI 狀態，匯出高解析度向量 PDF 較繁瑣。
- **RealityKit（3D）**：雖為 Apple 新一代 AR 引擎，但對於純離線白模設計圖的自由軌道相機控制、快速程序化組合家具網格與直接將修改後場景寫出 `.usdz`（`SCNScene.write(to:)`），SceneKit 成熟穩定且程式碼精簡許多。

## Consequences

- SwiftUI `Canvas` 搭配手勢可直接達成 120Hz 流暢縮放、拖曳家具與 `ImageRenderer` 一鍵輸出高畫質 PNG / PDF。
- SceneKit 可將使用者增刪家具後的最新 3D 場景直接透過 `SCNScene.write(to:)` 輸出為標準 `.usdz`，確保匯出結果與畫面 100% 一致。
