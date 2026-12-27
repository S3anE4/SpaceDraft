import Foundation

/// 空間物件（可被系統辨識或由使用者自行新增的室內家具與家電，支援移除、還原、移動、旋轉與調整尺寸）
public struct RoomItem: Identifiable, Codable, Hashable, Sendable {
    public enum Origin: String, Codable, Hashable, Sendable {
        /// 由即時空間掃描自動辨識
        case scanned
        /// 由使用者事後手動新增
        case userAdded

        public var localizedLabel: String {
            switch self {
            case .scanned: return "掃描辨識"
            case .userAdded: return "使用者新增"
            }
        }
    }

    public enum CategoryGroup: String, CaseIterable, Identifiable, Sendable {
        case living = "客廳與起居"
        case bedroom = "臥室"
        case kitchenDining = "餐廚"
        case bathroom = "衛浴與洗曬"
        case custom = "家電與自訂"

        public var id: String { rawValue }
    }

    public enum Category: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
        // Apple RoomPlan 原生 16 種辨識分類
        case sofa
        case table
        case chair
        case bed
        case storage
        case television
        case refrigerator
        case stove
        case oven
        case dishwasher
        case sink
        case toilet
        case bathtub
        case washerDryer
        case fireplace
        case stairs

        // 擴充常見室內與台灣居家自訂分類
        case desk
        case wardrobe
        case kitchenIsland
        case airConditioner
        case plant
        case customBox

        public var id: String { rawValue }

        public var localizedName: String {
            switch self {
            case .sofa: return "沙發"
            case .table: return "桌子"
            case .chair: return "椅子"
            case .bed: return "床鋪"
            case .storage: return "收納櫃"
            case .television: return "電視"
            case .refrigerator: return "冰箱"
            case .stove: return "爐台"
            case .oven: return "烤箱"
            case .dishwasher: return "洗碗機"
            case .sink: return "洗手台"
            case .toilet: return "馬桶"
            case .bathtub: return "浴缸"
            case .washerDryer: return "洗烘衣機"
            case .fireplace: return "壁爐"
            case .stairs: return "樓梯"
            case .desk: return "書桌"
            case .wardrobe: return "衣櫃"
            case .kitchenIsland: return "中島吧台"
            case .airConditioner: return "冷氣機"
            case .plant: return "盆栽"
            case .customBox: return "自訂物件"
            }
        }

        public var sfSymbolName: String {
            switch self {
            case .sofa: return "sofa.fill"
            case .table: return "table.furniture.fill"
            case .chair: return "chair.lounge.fill"
            case .bed: return "bed.double.fill"
            case .storage: return "cabinet.fill"
            case .television: return "tv.fill"
            case .refrigerator: return "refrigerator.fill"
            case .stove: return "cooktop.fill"
            case .oven: return "oven.fill"
            case .dishwasher: return "dishwasher.fill"
            case .sink: return "sink.fill"
            case .toilet: return "toilet.fill"
            case .bathtub: return "bathtub.fill"
            case .washerDryer: return "washer.fill"
            case .fireplace: return "fireplace.fill"
            case .stairs: return "stairs"
            case .desk: return "desktopcomputer"
            case .wardrobe: return "door.french.closed"
            case .kitchenIsland: return "rectangle.split.3x1.fill"
            case .airConditioner: return "air.conditioner.horizontal.fill"
            case .plant: return "leaf.fill"
            case .customBox: return "shippingbox.fill"
            }
        }

        public var group: CategoryGroup {
            switch self {
            case .sofa, .television, .fireplace, .stairs:
                return .living
            case .bed, .wardrobe, .desk:
                return .bedroom
            case .table, .chair, .refrigerator, .stove, .oven, .dishwasher, .kitchenIsland:
                return .kitchenDining
            case .sink, .toilet, .bathtub, .washerDryer:
                return .bathroom
            case .storage, .airConditioner, .plant, .customBox:
                return .custom
            }
        }

        /// 新增物件時的預設尺寸（寬, 高, 深，單位：公尺）
        public var defaultDimensions: GeometryMath.Vector3 {
            switch self {
            case .sofa: return .init(x: 2.10, y: 0.85, z: 0.90)
            case .table: return .init(x: 1.50, y: 0.75, z: 0.85)
            case .chair: return .init(x: 0.55, y: 0.85, z: 0.55)
            case .bed: return .init(x: 1.80, y: 0.55, z: 2.00)
            case .storage: return .init(x: 1.20, y: 1.60, z: 0.45)
            case .television: return .init(x: 1.45, y: 0.85, z: 0.12)
            case .refrigerator: return .init(x: 0.75, y: 1.85, z: 0.75)
            case .stove: return .init(x: 0.80, y: 0.85, z: 0.60)
            case .oven: return .init(x: 0.60, y: 0.65, z: 0.60)
            case .dishwasher: return .init(x: 0.60, y: 0.82, z: 0.60)
            case .sink: return .init(x: 0.75, y: 0.85, z: 0.55)
            case .toilet: return .init(x: 0.42, y: 0.75, z: 0.68)
            case .bathtub: return .init(x: 1.65, y: 0.58, z: 0.78)
            case .washerDryer: return .init(x: 0.65, y: 0.88, z: 0.65)
            case .fireplace: return .init(x: 1.30, y: 1.10, z: 0.45)
            case .stairs: return .init(x: 1.10, y: 2.40, z: 2.60)
            case .desk: return .init(x: 1.40, y: 0.75, z: 0.70)
            case .wardrobe: return .init(x: 1.80, y: 2.10, z: 0.60)
            case .kitchenIsland: return .init(x: 2.00, y: 0.90, z: 0.90)
            case .airConditioner: return .init(x: 0.95, y: 0.30, z: 0.24)
            case .plant: return .init(x: 0.45, y: 1.20, z: 0.45)
            case .customBox: return .init(x: 1.00, y: 0.80, z: 0.60)
            }
        }

        /// 預設十六進位色票（讓 2D 與 3D 渲染具有柔和專業的建築設計圖質感）
        public var defaultHexColor: String {
            switch self {
            case .sofa: return "#5B7FA6"
            case .table, .desk, .kitchenIsland: return "#B08968"
            case .chair: return "#8D99AE"
            case .bed: return "#7F8FA6"
            case .storage, .wardrobe: return "#9C8168"
            case .television: return "#343A40"
            case .refrigerator, .washerDryer, .dishwasher: return "#CBD5E1"
            case .stove, .oven: return "#495057"
            case .sink, .toilet, .bathtub: return "#E2E8F0"
            case .fireplace: return "#A44A3F"
            case .stairs: return "#9CA3AF"
            case .airConditioner: return "#F1F5F9"
            case .plant: return "#4D9078"
            case .customBox: return "#7C6F9F"
            }
        }
    }

    public var id: UUID
    public var category: Category
    public var customName: String?
    /// 物件中心世界座標（公尺），y 為物件垂直中心
    public var position: GeometryMath.Vector3
    /// 尺寸（x = 寬度, y = 高度, z = 深度，單位：公尺）
    public var dimensions: GeometryMath.Vector3
    /// 繞 Y 軸水平旋轉角（弧度）
    public var yaw: Float
    /// 來源：掃描辨識或使用者新增
    public var origin: Origin
    /// 軟刪除標記（掃描辨識物件被移除時設為 true，可隨時還原）
    public var isRemoved: Bool
    /// 自訂色票（HEX，例如 "#5B7FA6"）
    public var colorHex: String
    /// 離地高度偏移（例如冷氣或壁掛電視），預設由 position.y 決定
    public var elevationMeters: Float

    public init(
        id: UUID = UUID(),
        category: Category,
        customName: String? = nil,
        position: GeometryMath.Vector3,
        dimensions: GeometryMath.Vector3? = nil,
        yaw: Float = 0,
        origin: Origin,
        isRemoved: Bool = false,
        colorHex: String? = nil,
        elevationMeters: Float = 0
    ) {
        let dims = dimensions ?? category.defaultDimensions
        self.id = id
        self.category = category
        self.customName = customName
        self.position = position
        self.dimensions = dims
        self.yaw = yaw
        self.origin = origin
        self.isRemoved = isRemoved
        self.colorHex = colorHex ?? category.defaultHexColor
        self.elevationMeters = elevationMeters
    }

    /// 顯示名稱（優先採用使用者自訂名稱）
    public var displayName: String {
        if let customName, !customName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return customName
        }
        return category.localizedName
    }

    public var center2D: GeometryMath.Point2D {
        GeometryMath.Point2D(x: position.x, z: position.z)
    }

    /// 2D 平面上的四個角點（用於選取與邊界計算）
    public var corners2D: [GeometryMath.Point2D] {
        GeometryMath.orientedRectCorners2D(
            center: center2D,
            width: dimensions.x,
            depth: dimensions.z,
            yaw: yaw
        )
    }

    /// 根據當前底面離地高度調整 position.y，讓模型穩穩貼合地面
    public mutating func snapToFloor(floorY: Float = 0) {
        position.y = floorY + elevationMeters + dimensions.y * 0.5
    }
}
