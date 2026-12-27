import Foundation

/// 空間量測顯示單位
public enum MeasurementUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case centimeters
    case meters
    case feet

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .centimeters: return "cm"
        case .meters: return "m"
        case .feet: return "ft"
        }
    }

    public var displayName: String {
        switch self {
        case .centimeters: return "公分 (cm)"
        case .meters: return "公尺 (m)"
        case .feet: return "英尺 (ft)"
        }
    }

    /// 格式化長度（輸入為公尺）
    public func formatLength(meters: Double) -> String {
        switch self {
        case .centimeters:
            return String(format: "%.0f cm", meters * 100.0)
        case .meters:
            return String(format: "%.2f m", meters)
        case .feet:
            return String(format: "%.1f ft", meters * 3.28084)
        }
    }
}

/// 面積顯示單位（台灣習慣「坪」與國際通用「平方公尺」）
public enum AreaUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case ping
    case squareMeters
    case squareFeet

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .ping: return "坪"
        case .squareMeters: return "平方公尺 (m²)"
        case .squareFeet: return "平方英尺 (ft²)"
        }
    }

    public func formatArea(squareMeters: Double) -> String {
        switch self {
        case .ping:
            let ping = squareMeters / GeometryMath.squareMetersPerPing
            return String(format: "%.2f 坪", ping)
        case .squareMeters:
            return String(format: "%.2f m²", squareMeters)
        case .squareFeet:
            return String(format: "%.1f ft²", squareMeters * 10.7639)
        }
    }
}

/// 房間分區資訊（多房間整戶格局時，用以標示各房間名稱與中心）
public struct RoomSection: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var center2D: GeometryMath.Point2D
    public var areaSquareMeters: Double

    public init(
        id: UUID = UUID(),
        name: String,
        center2D: GeometryMath.Point2D,
        areaSquareMeters: Double
    ) {
        self.id = id
        self.name = name
        self.center2D = center2D
        self.areaSquareMeters = areaSquareMeters
    }
}

/// 空間專案（單一資料來源：同時驅動 2D 平面設計圖、3D 模型渲染、物件增刪與匯出）
public struct SpaceProject: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var createdAt: Date
    public var updatedAt: Date
    public var isDemo: Bool
    public var measurementUnit: MeasurementUnit
    public var areaUnit: AreaUnit
    public var roomSections: [RoomSection]
    public var surfaces: [ArchitecturalSurface]
    public var items: [RoomItem]

    public init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        isDemo: Bool = false,
        measurementUnit: MeasurementUnit = .centimeters,
        areaUnit: AreaUnit = .ping,
        roomSections: [RoomSection] = [],
        surfaces: [ArchitecturalSurface] = [],
        items: [RoomItem] = []
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.isDemo = isDemo
        self.measurementUnit = measurementUnit
        self.areaUnit = areaUnit
        self.roomSections = roomSections
        self.surfaces = surfaces
        self.items = items
    }

    /// 目前顯示中（未被移除）的空間物件
    public var activeItems: [RoomItem] {
        items.filter { !$0.isRemoved }
    }

    /// 已被使用者移除但可隨時還原的掃描物件
    public var removedScannedItems: [RoomItem] {
        items.filter { $0.isRemoved && $0.origin == .scanned }
    }

    public var walls: [ArchitecturalSurface] {
        surfaces.filter { $0.kind == .wall }
    }

    public var doors: [ArchitecturalSurface] {
        surfaces.filter { $0.kind == .door }
    }

    public var windows: [ArchitecturalSurface] {
        surfaces.filter { $0.kind == .window }
    }

    public var openings: [ArchitecturalSurface] {
        surfaces.filter { $0.kind == .opening }
    }

    public var floors: [ArchitecturalSurface] {
        surfaces.filter { $0.kind == .floor }
    }

    /// 估算地板基準高度 Y（預設 0）
    public var baseFloorY: Float {
        if let floor = floors.first {
            return floor.position.y
        }
        if let minWallBottom = walls.map({ $0.position.y - $0.dimensions.y * 0.5 }).min() {
            return minWallBottom
        }
        return 0
    }

    /// 計算整個空間總面積（平方公尺）
    public var totalAreaSquareMeters: Double {
        let floorSum = floors.reduce(0.0) { $0 + $1.floorAreaSquareMeters }
        if floorSum > 0.1 {
            return floorSum
        }
        // 若掃描資料未包含地板面，退而求其次使用牆面包圍盒估算
        let bounds = bounds2D
        return Double(bounds.width) * Double(bounds.depth)
    }

    /// 空間在 2D 平面上的總體包圍盒
    public var bounds2D: GeometryMath.Bounds2D {
        var pts: [GeometryMath.Point2D] = []
        for surface in surfaces {
            if !surface.polygon2D.isEmpty {
                pts.append(contentsOf: surface.polygon2D)
            } else {
                let seg = surface.segmentEndpoints2D
                pts.append(seg.start)
                pts.append(seg.end)
            }
        }
        for item in activeItems {
            pts.append(contentsOf: item.corners2D)
        }
        return GeometryMath.boundingBox(of: pts)
    }

    // MARK: - 物件編輯操作

    /// 移除指定物件（掃描物件採軟刪除以利還原；使用者新增物件直接刪除）
    public mutating func removeItem(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        if items[index].origin == .scanned {
            items[index].isRemoved = true
        } else {
            items.remove(at: index)
        }
        updatedAt = Date()
    }

    /// 還原先前被移除的掃描物件
    public mutating func restoreItem(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].isRemoved = false
        updatedAt = Date()
    }

    /// 新增使用者自訂物件並自動貼合地板
    @discardableResult
    public mutating func addCustomItem(
        category: RoomItem.Category,
        customName: String? = nil,
        at center: GeometryMath.Point2D? = nil,
        dimensions: GeometryMath.Vector3? = nil,
        yaw: Float = 0,
        colorHex: String? = nil
    ) -> RoomItem {
        let targetCenter = center ?? GeometryMath.Point2D(
            x: bounds2D.centerX,
            z: bounds2D.centerZ
        )
        let dims = dimensions ?? category.defaultDimensions
        let elevation: Float = (category == .airConditioner) ? 2.1 : 0.0
        var item = RoomItem(
            category: category,
            customName: customName,
            position: GeometryMath.Vector3(
                x: targetCenter.x,
                y: baseFloorY + elevation + dims.y * 0.5,
                z: targetCenter.z
            ),
            dimensions: dims,
            yaw: yaw,
            origin: .userAdded,
            isRemoved: false,
            colorHex: colorHex,
            elevationMeters: elevation
        )
        item.snapToFloor(floorY: baseFloorY)
        items.append(item)
        updatedAt = Date()
        return item
    }

    /// 更新指定物件
    public mutating func updateItem(_ updated: RoomItem) {
        guard let index = items.firstIndex(where: { $0.id == updated.id }) else { return }
        var item = updated
        item.snapToFloor(floorY: baseFloorY)
        items[index] = item
        updatedAt = Date()
    }
}
