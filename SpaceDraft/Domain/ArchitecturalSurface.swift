import Foundation

/// 建築結構面（牆面、門扇、窗戶、開口、地板），構成空間骨架，不可當作家具任意移除
public struct ArchitecturalSurface: Identifiable, Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Hashable, Sendable {
        case wall
        case door
        case window
        case opening
        case floor

        public var localizedName: String {
            switch self {
            case .wall: return "牆面"
            case .door: return "門"
            case .window: return "窗戶"
            case .opening: return "開口"
            case .floor: return "地板"
            }
        }
    }

    public enum ConfidenceLevel: String, Codable, Hashable, Sendable {
        case high
        case medium
        case low
    }

    public var id: UUID
    public var kind: Kind
    /// 中心世界座標（公尺）
    public var position: GeometryMath.Vector3
    /// 尺寸（x = 寬度/長度, y = 高度, z = 厚度，單位：公尺）
    public var dimensions: GeometryMath.Vector3
    /// 繞 Y 軸水平旋轉角（弧度）
    public var yaw: Float
    /// 門是否為開啟狀態（僅 kind == .door 有意義）
    public var isDoorOpen: Bool?
    /// 地板或非矩形牆面的世界 2D 多邊形頂點（用於精準面積與 L 型地板繪製）
    public var polygon2D: [GeometryMath.Point2D]
    /// 偵測信心度
    public var confidence: ConfidenceLevel
    /// 所屬房間識別碼（多房間合併時使用）
    public var roomSectionID: UUID?

    public init(
        id: UUID = UUID(),
        kind: Kind,
        position: GeometryMath.Vector3,
        dimensions: GeometryMath.Vector3,
        yaw: Float,
        isDoorOpen: Bool? = nil,
        polygon2D: [GeometryMath.Point2D] = [],
        confidence: ConfidenceLevel = .high,
        roomSectionID: UUID? = nil
    ) {
        self.id = id
        self.kind = kind
        self.position = position
        self.dimensions = dimensions
        self.yaw = yaw
        self.isDoorOpen = isDoorOpen
        self.polygon2D = polygon2D
        self.confidence = confidence
        self.roomSectionID = roomSectionID
    }

    /// 2D 平面上的中心點
    public var center2D: GeometryMath.Point2D {
        GeometryMath.Point2D(x: position.x, z: position.z)
    }

    /// 結構面在 2D 平面上的兩個端點（適用於牆面、門、窗、開口）
    public var segmentEndpoints2D: (start: GeometryMath.Point2D, end: GeometryMath.Point2D) {
        let halfLength = dimensions.x * 0.5
        let start = GeometryMath.localOffsetToWorld2D(
            center: center2D,
            localX: -halfLength,
            localZ: 0,
            yaw: yaw
        )
        let end = GeometryMath.localOffsetToWorld2D(
            center: center2D,
            localX: halfLength,
            localZ: 0,
            yaw: yaw
        )
        return (start, end)
    }

    /// 寬度／長度（公尺）
    public var lengthMeters: Double {
        Double(dimensions.x)
    }

    /// 高度（公尺）
    public var heightMeters: Double {
        Double(dimensions.y)
    }

    /// 若為地板，計算其面積（平方公尺）
    public var floorAreaSquareMeters: Double {
        guard kind == .floor else { return 0 }
        if polygon2D.count >= 3 {
            return GeometryMath.polygonArea(polygon2D)
        }
        return Double(dimensions.x) * Double(dimensions.z > 0.01 ? dimensions.z : dimensions.y)
    }
}
