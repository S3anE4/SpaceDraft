---
status: accepted
---

# 以 iOS 17+ CapturedStructure 搭配獨立可編輯的 SpaceProject 作為單一資料源

我們將最低系統版本設為 iOS 17.0，掃描階段支援透過 `RoomBuilder` 與 `StructureBuilder` 合併多房間為 `CapturedStructure`，並在掃描完成後立即轉換為自有的 `SpaceProject` 領域模型（分離不可移除的 `ArchitecturalSurface` 與可增刪改的 `RoomItem`），作為 2D 設計圖、3D 渲染與匯出功能的唯一資料來源。

## Considered Options

- **直接使用 `CapturedRoom` 作為 App 狀態**：`CapturedRoom` 與 `CapturedStructure` 為 Apple 唯讀結構，無法直接支援事後刪除、新增、移動家具或加上自訂物件類型。
- **只支援單一房間（iOS 16 API）**：無法滿足整戶格局量測需求，事後要升級多房間合併會迫使資料模型大改。

## Consequences

- 2D 與 3D 檢視共享完全一致的幾何資料，任何物件新增、移除、旋轉或尺寸調整都能即時雙向同步。
- 掃描辨識物件採用軟刪除（保留原始紀錄），使用者可隨時還原誤刪的家具。
