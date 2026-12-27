import Foundation

/// 內建範例空間產生器（兩房一廳標準住宅格局，供無 LiDAR 裝置、初次體驗與 App Store 審查測試）
enum DemoProjectFactory {
    static func makeSampleApartment() -> SpaceProject {
        let livingRoomID = UUID()
        let bedroomID = UUID()
        let studyRoomID = UUID()

        // 總範圍：寬 8.0m (x: -4.0 ~ +4.0)，深 6.0m (z: -3.0 ~ +3.0)
        // 客餐廳：x: -4.0 ~ +1.0, z: -3.0 ~ +3.0 (5.0m x 6.0m = 30.0 m²)
        // 主臥室：x: +1.0 ~ +4.0, z: -3.0 ~ +0.4 (3.0m x 3.4m = 10.2 m²)
        // 書房：  x: +1.0 ~ +4.0, z: +0.4 ~ +3.0 (3.0m x 2.6m = 7.8 m²)
        // 總面積：48.0 m² ≈ 14.52 坪
        let wallHeight: Float = 2.75
        let wallThick: Float = 0.14
        let wallY: Float = wallHeight * 0.5

        var surfaces: [ArchitecturalSurface] = []

        // 地板多邊形
        surfaces.append(
            ArchitecturalSurface(
                kind: .floor,
                position: .init(x: -1.5, y: 0, z: 0),
                dimensions: .init(x: 5.0, y: 0.02, z: 6.0),
                yaw: 0,
                polygon2D: [
                    .init(x: -4.0, z: -3.0),
                    .init(x: 1.0, z: -3.0),
                    .init(x: 1.0, z: 3.0),
                    .init(x: -4.0, z: 3.0)
                ],
                roomSectionID: livingRoomID
            )
        )
        surfaces.append(
            ArchitecturalSurface(
                kind: .floor,
                position: .init(x: 2.5, y: 0, z: -1.3),
                dimensions: .init(x: 3.0, y: 0.02, z: 3.4),
                yaw: 0,
                polygon2D: [
                    .init(x: 1.0, z: -3.0),
                    .init(x: 4.0, z: -3.0),
                    .init(x: 4.0, z: 0.4),
                    .init(x: 1.0, z: 0.4)
                ],
                roomSectionID: bedroomID
            )
        )
        surfaces.append(
            ArchitecturalSurface(
                kind: .floor,
                position: .init(x: 2.5, y: 0, z: 1.7),
                dimensions: .init(x: 3.0, y: 0.02, z: 2.6),
                yaw: 0,
                polygon2D: [
                    .init(x: 1.0, z: 0.4),
                    .init(x: 4.0, z: 0.4),
                    .init(x: 4.0, z: 3.0),
                    .init(x: 1.0, z: 3.0)
                ],
                roomSectionID: studyRoomID
            )
        )

        // 外圍四面牆
        // 北牆 (z = -3.0, 長 8.0m)
        surfaces.append(ArchitecturalSurface(
            kind: .wall,
            position: .init(x: 0.0, y: wallY, z: -3.0),
            dimensions: .init(x: 8.0, y: wallHeight, z: wallThick),
            yaw: 0
        ))
        // 南牆 (z = +3.0, 長 8.0m)
        surfaces.append(ArchitecturalSurface(
            kind: .wall,
            position: .init(x: 0.0, y: wallY, z: 3.0),
            dimensions: .init(x: 8.0, y: wallHeight, z: wallThick),
            yaw: 0
        ))
        // 西牆 (x = -4.0, 長 6.0m, yaw = pi/2)
        surfaces.append(ArchitecturalSurface(
            kind: .wall,
            position: .init(x: -4.0, y: wallY, z: 0.0),
            dimensions: .init(x: 6.0, y: wallHeight, z: wallThick),
            yaw: .pi / 2
        ))
        // 東牆 (x = +4.0, 長 6.0m, yaw = pi/2)
        surfaces.append(ArchitecturalSurface(
            kind: .wall,
            position: .init(x: 4.0, y: wallY, z: 0.0),
            dimensions: .init(x: 6.0, y: wallHeight, z: wallThick),
            yaw: .pi / 2
        ))

        // 室內隔間牆
        // 客廳與臥室/書房隔間牆 (x = +1.0, 長 6.0m)
        surfaces.append(ArchitecturalSurface(
            kind: .wall,
            position: .init(x: 1.0, y: wallY, z: 0.0),
            dimensions: .init(x: 6.0, y: wallHeight, z: wallThick),
            yaw: .pi / 2
        ))
        // 主臥與書房隔間牆 (z = +0.4, x: 1.0 ~ 4.0, 長 3.0m)
        surfaces.append(ArchitecturalSurface(
            kind: .wall,
            position: .init(x: 2.5, y: wallY, z: 0.4),
            dimensions: .init(x: 3.0, y: wallHeight, z: wallThick),
            yaw: 0
        ))

        // 門與窗
        // 玄關大門 (南牆左側)
        surfaces.append(ArchitecturalSurface(
            kind: .door,
            position: .init(x: -2.8, y: 1.05, z: 3.0),
            dimensions: .init(x: 0.95, y: 2.10, z: 0.16),
            yaw: 0,
            isDoorOpen: false
        ))
        // 主臥房門
        surfaces.append(ArchitecturalSurface(
            kind: .door,
            position: .init(x: 1.0, y: 1.05, z: -0.6),
            dimensions: .init(x: 0.85, y: 2.10, z: 0.16),
            yaw: .pi / 2,
            isDoorOpen: true
        ))
        // 書房門
        surfaces.append(ArchitecturalSurface(
            kind: .door,
            position: .init(x: 1.0, y: 1.05, z: 1.5),
            dimensions: .init(x: 0.85, y: 2.10, z: 0.16),
            yaw: .pi / 2,
            isDoorOpen: true
        ))
        // 客廳大落地窗 (北牆)
        surfaces.append(ArchitecturalSurface(
            kind: .window,
            position: .init(x: -1.5, y: 1.35, z: -3.0),
            dimensions: .init(x: 2.60, y: 1.90, z: 0.18),
            yaw: 0
        ))
        // 主臥對外窗 (東牆)
        surfaces.append(ArchitecturalSurface(
            kind: .window,
            position: .init(x: 4.0, y: 1.40, z: -1.3),
            dimensions: .init(x: 1.60, y: 1.40, z: 0.18),
            yaw: .pi / 2
        ))
        // 書房對外窗 (東牆)
        surfaces.append(ArchitecturalSurface(
            kind: .window,
            position: .init(x: 4.0, y: 1.40, z: 1.7),
            dimensions: .init(x: 1.30, y: 1.30, z: 0.18),
            yaw: .pi / 2
        ))

        // 掃描辨識出的室內空間物件（皆可在 App 中自由移除、還原、移動與調整尺寸）
        let rawItems: [RoomItem] = [
            // 客廳
            RoomItem(
                category: .sofa,
                customName: "三人布沙發",
                position: .init(x: -1.6, y: 0.425, z: -1.5),
                dimensions: .init(x: 2.30, y: 0.85, z: 0.92),
                yaw: 0,
                origin: .scanned
            ),
            RoomItem(
                category: .table,
                customName: "客廳茶几",
                position: .init(x: -1.6, y: 0.225, z: -0.25),
                dimensions: .init(x: 1.20, y: 0.45, z: 0.65),
                yaw: 0,
                origin: .scanned
            ),
            RoomItem(
                category: .television,
                customName: "65 吋電視",
                position: .init(x: -3.72, y: 1.05, z: -0.8),
                dimensions: .init(x: 1.46, y: 0.84, z: 0.12),
                yaw: .pi / 2,
                origin: .scanned,
                elevationMeters: 0.63
            ),
            RoomItem(
                category: .storage,
                customName: "電視矮櫃",
                position: .init(x: -3.65, y: 0.275, z: -0.8),
                dimensions: .init(x: 2.00, y: 0.55, z: 0.45),
                yaw: .pi / 2,
                origin: .scanned
            ),
            RoomItem(
                category: .plant,
                customName: "龜背芋盆栽",
                position: .init(x: -3.45, y: 0.60, z: -2.45),
                dimensions: .init(x: 0.48, y: 1.20, z: 0.48),
                yaw: 0,
                origin: .scanned
            ),

            // 餐廳區
            RoomItem(
                category: .table,
                customName: "實木餐桌",
                position: .init(x: -0.7, y: 0.375, z: 1.5),
                dimensions: .init(x: 1.60, y: 0.75, z: 0.90),
                yaw: 0,
                origin: .scanned
            ),
            RoomItem(
                category: .chair,
                customName: "餐椅 A",
                position: .init(x: -1.05, y: 0.425, z: 0.80),
                dimensions: .init(x: 0.48, y: 0.85, z: 0.48),
                yaw: 0,
                origin: .scanned
            ),
            RoomItem(
                category: .chair,
                customName: "餐椅 B",
                position: .init(x: -0.35, y: 0.425, z: 0.80),
                dimensions: .init(x: 0.48, y: 0.85, z: 0.48),
                yaw: 0,
                origin: .scanned
            ),
            RoomItem(
                category: .refrigerator,
                customName: "雙門冰箱",
                position: .init(x: 0.48, y: 0.925, z: 2.40),
                dimensions: .init(x: 0.76, y: 1.85, z: 0.74),
                yaw: 0,
                origin: .scanned
            ),

            // 主臥室
            RoomItem(
                category: .bed,
                customName: "雙人加大床",
                position: .init(x: 2.75, y: 0.28, z: -1.65),
                dimensions: .init(x: 1.82, y: 0.56, z: 2.02),
                yaw: -.pi / 2,
                origin: .scanned
            ),
            RoomItem(
                category: .wardrobe,
                customName: "系統衣櫃",
                position: .init(x: 2.35, y: 1.05, z: -0.02),
                dimensions: .init(x: 1.90, y: 2.10, z: 0.58),
                yaw: 0,
                origin: .scanned
            ),

            // 書房
            RoomItem(
                category: .desk,
                customName: "升降書桌",
                position: .init(x: 3.10, y: 0.375, z: 1.75),
                dimensions: .init(x: 1.50, y: 0.75, z: 0.72),
                yaw: .pi / 2,
                origin: .scanned
            ),
            RoomItem(
                category: .chair,
                customName: "人體工學椅",
                position: .init(x: 2.30, y: 0.45, z: 1.75),
                dimensions: .init(x: 0.62, y: 0.90, z: 0.62),
                yaw: .pi / 2,
                origin: .scanned
            )
        ]

        let sections = [
            RoomSection(id: livingRoomID, name: "客餐廳", center2D: .init(x: -1.5, z: 0.0), areaSquareMeters: 30.0),
            RoomSection(id: bedroomID, name: "主臥室", center2D: .init(x: 2.5, z: -1.3), areaSquareMeters: 10.2),
            RoomSection(id: studyRoomID, name: "書房", center2D: .init(x: 2.5, z: 1.7), areaSquareMeters: 7.8)
        ]

        return SpaceProject(
            name: "範例空間：兩房一廳住宅",
            isDemo: true,
            measurementUnit: .centimeters,
            areaUnit: .ping,
            roomSections: sections,
            surfaces: surfaces,
            items: rawItems
        )
    }
}
