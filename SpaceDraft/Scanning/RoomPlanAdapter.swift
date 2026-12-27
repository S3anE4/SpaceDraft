import Foundation
import RoomPlan
import simd

/// 將 Apple RoomPlan 的唯讀掃描資料（CapturedRoom / CapturedStructure）轉換為可編輯的 SpaceProject 領域模型
enum RoomPlanAdapter {
    /// 從單一房間掃描結果建立 SpaceProject
    static func makeProject(from room: CapturedRoom, name: String) -> SpaceProject {
        let sectionID = UUID()
        var surfaces: [ArchitecturalSurface] = []
        surfaces.append(contentsOf: room.walls.map { convertSurface($0, roomSectionID: sectionID) })
        surfaces.append(contentsOf: room.doors.map { convertSurface($0, roomSectionID: sectionID) })
        surfaces.append(contentsOf: room.windows.map { convertSurface($0, roomSectionID: sectionID) })
        surfaces.append(contentsOf: room.openings.map { convertSurface($0, roomSectionID: sectionID) })
        surfaces.append(contentsOf: room.floors.map { convertSurface($0, roomSectionID: sectionID) })

        let items = room.objects.map { convertObject($0) }

        let floorArea = surfaces
            .filter { $0.kind == .floor }
            .reduce(0.0) { $0 + $1.floorAreaSquareMeters }
        let tempProject = SpaceProject(name: name, surfaces: surfaces, items: items)
        let center = GeometryMath.Point2D(x: tempProject.bounds2D.centerX, z: tempProject.bounds2D.centerZ)
        let section = RoomSection(
            id: sectionID,
            name: "房間 1",
            center2D: center,
            areaSquareMeters: floorArea > 0.1 ? floorArea : tempProject.totalAreaSquareMeters
        )

        return SpaceProject(
            name: name,
            isDemo: false,
            measurementUnit: .centimeters,
            areaUnit: .ping,
            roomSections: [section],
            surfaces: surfaces,
            items: items
        )
    }

    /// 從 iOS 17+ 多房間合併結果（CapturedStructure）建立整戶 SpaceProject
    static func makeProject(from structure: CapturedStructure, name: String) -> SpaceProject {
        var surfaces: [ArchitecturalSurface] = []
        surfaces.append(contentsOf: structure.walls.map { convertSurface($0, roomSectionID: nil) })
        surfaces.append(contentsOf: structure.doors.map { convertSurface($0, roomSectionID: nil) })
        surfaces.append(contentsOf: structure.windows.map { convertSurface($0, roomSectionID: nil) })
        surfaces.append(contentsOf: structure.openings.map { convertSurface($0, roomSectionID: nil) })
        surfaces.append(contentsOf: structure.floors.map { convertSurface($0, roomSectionID: nil) })

        let items = structure.objects.map { convertObject($0) }

        var sections: [RoomSection] = []
        for (idx, room) in structure.rooms.enumerated() {
            let roomSurfaces = room.floors.map { convertSurface($0, roomSectionID: nil) }
            let roomWalls = room.walls.map { convertSurface($0, roomSectionID: nil) }
            let temp = SpaceProject(name: "", surfaces: roomSurfaces + roomWalls, items: [])
            let area = roomSurfaces.reduce(0.0) { $0 + $1.floorAreaSquareMeters }
            sections.append(
                RoomSection(
                    name: "空間 \(idx + 1)",
                    center2D: .init(x: temp.bounds2D.centerX, z: temp.bounds2D.centerZ),
                    areaSquareMeters: area > 0.1 ? area : temp.totalAreaSquareMeters
                )
            )
        }

        return SpaceProject(
            name: name,
            isDemo: false,
            measurementUnit: .centimeters,
            areaUnit: .ping,
            roomSections: sections,
            surfaces: surfaces,
            items: items
        )
    }

    // MARK: - Surface & Object Conversion

    private static func convertSurface(
        _ surface: CapturedRoom.Surface,
        roomSectionID: UUID?
    ) -> ArchitecturalSurface {
        let kind: ArchitecturalSurface.Kind
        var isDoorOpen: Bool?

        switch surface.category {
        case .wall:
            kind = .wall
        case .door(let open):
            kind = .door
            isDoorOpen = open
        case .window:
            kind = .window
        case .opening:
            kind = .opening
        case .floor:
            kind = .floor
        @unknown default:
            kind = .wall
        }

        let position = GeometryMath.extractPosition(from: surface.transform)
        let yaw = GeometryMath.extractYaw(from: surface.transform)
        let polygon2D = surface.polygonCorners.map { corner in
            GeometryMath.transformPointToWorld2D(corner, transform: surface.transform)
        }

        return ArchitecturalSurface(
            id: surface.identifier,
            kind: kind,
            position: position,
            dimensions: GeometryMath.Vector3(surface.dimensions),
            yaw: yaw,
            isDoorOpen: isDoorOpen,
            polygon2D: polygon2D,
            confidence: convertConfidence(surface.confidence),
            roomSectionID: roomSectionID
        )
    }

    private static func convertObject(_ object: CapturedRoom.Object) -> RoomItem {
        let category = convertCategory(object.category)
        let position = GeometryMath.extractPosition(from: object.transform)
        let yaw = GeometryMath.extractYaw(from: object.transform)
        let dims = GeometryMath.Vector3(object.dimensions)

        return RoomItem(
            id: object.identifier,
            category: category,
            customName: nil,
            position: position,
            dimensions: dims,
            yaw: yaw,
            origin: .scanned,
            isRemoved: false,
            colorHex: category.defaultHexColor,
            elevationMeters: max(0, position.y - dims.y * 0.5)
        )
    }

    private static func convertCategory(_ category: CapturedRoom.Object.Category) -> RoomItem.Category {
        switch category {
        case .bathtub: return .bathtub
        case .bed: return .bed
        case .chair: return .chair
        case .dishwasher: return .dishwasher
        case .fireplace: return .fireplace
        case .oven: return .oven
        case .refrigerator: return .refrigerator
        case .sink: return .sink
        case .sofa: return .sofa
        case .stairs: return .stairs
        case .storage: return .storage
        case .stove: return .stove
        case .table: return .table
        case .television: return .television
        case .toilet: return .toilet
        case .washerDryer: return .washerDryer
        @unknown default: return .customBox
        }
    }

    private static func convertConfidence(_ confidence: CapturedRoom.Confidence) -> ArchitecturalSurface.ConfidenceLevel {
        switch confidence {
        case .high: return .high
        case .medium: return .medium
        case .low: return .low
        @unknown default: return .medium
        }
    }
}
