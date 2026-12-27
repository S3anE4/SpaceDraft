import Foundation
import simd

/// 空間幾何與座標換算工具（2D 俯視圖與 3D SceneKit 共用）
public enum GeometryMath {
    /// 一坪對應的平方公尺數（台灣常用面積換算）
    public static let squareMetersPerPing: Double = 3.305785

    /// 3D 向量（可 Codable 持久化）
    public struct Vector3: Codable, Hashable, Sendable {
        public var x: Float
        public var y: Float
        public var z: Float

        public init(x: Float, y: Float, z: Float) {
            self.x = x
            self.y = y
            self.z = z
        }

        public init(_ simd: SIMD3<Float>) {
            self.x = simd.x
            self.y = simd.y
            self.z = simd.z
        }

        public var simd: SIMD3<Float> {
            SIMD3<Float>(x, y, z)
        }
    }

    /// 2D 平面點（對應世界座標 X 與 Z）
    public struct Point2D: Codable, Hashable, Sendable {
        public var x: Float
        public var z: Float

        public init(x: Float, z: Float) {
            self.x = x
            self.z = z
        }
    }

    /// 2D 平面軸對齊包圍盒
    public struct Bounds2D: Hashable, Sendable {
        public var minX: Float
        public var maxX: Float
        public var minZ: Float
        public var maxZ: Float

        public var width: Float { max(0.001, maxX - minX) }
        public var depth: Float { max(0.001, maxZ - minZ) }
        public var centerX: Float { (minX + maxX) * 0.5 }
        public var centerZ: Float { (minZ + maxZ) * 0.5 }

        public init(minX: Float, maxX: Float, minZ: Float, maxZ: Float) {
            self.minX = minX
            self.maxX = maxX
            self.minZ = minZ
            self.maxZ = maxZ
        }
    }

    /// 從右手座標系 4x4 矩陣提取世界位置
    public static func extractPosition(from transform: simd_float4x4) -> Vector3 {
        Vector3(
            x: transform.columns.3.x,
            y: transform.columns.3.y,
            z: transform.columns.3.z
        )
    }

    /// 從右手座標系 4x4 矩陣提取繞 Y 軸水平旋轉角（弧度）
    /// SceneKit eulerAngles.y 與 SwiftUI 2D Canvas rotate(-yaw) 完全一致
    public static func extractYaw(from transform: simd_float4x4) -> Float {
        atan2(-transform.columns.0.z, transform.columns.0.x)
    }

    /// 將局部 3D 頂點透過 4x4 矩陣轉換為世界 2D 平面點 (x, z)
    public static func transformPointToWorld2D(_ localPoint: SIMD3<Float>, transform: simd_float4x4) -> Point2D {
        let homogeneous = SIMD4<Float>(localPoint.x, localPoint.y, localPoint.z, 1.0)
        let world = transform * homogeneous
        return Point2D(x: world.x, z: world.z)
    }

    /// 將局部 2D 偏移量依繞 Y 軸角度 yaw 轉換為世界 2D 點
    public static func localOffsetToWorld2D(
        center: Point2D,
        localX: Float,
        localZ: Float,
        yaw: Float
    ) -> Point2D {
        let c = cos(yaw)
        let s = sin(yaw)
        let wx = center.x + localX * c + localZ * s
        let wz = center.z - localX * s + localZ * c
        return Point2D(x: wx, z: wz)
    }

    /// 計算局部矩形在世界 2D 平面的四個頂點（順時針）
    public static func orientedRectCorners2D(
        center: Point2D,
        width: Float,
        depth: Float,
        yaw: Float
    ) -> [Point2D] {
        let hw = width * 0.5
        let hd = depth * 0.5
        return [
            localOffsetToWorld2D(center: center, localX: -hw, localZ: -hd, yaw: yaw),
            localOffsetToWorld2D(center: center, localX: hw, localZ: -hd, yaw: yaw),
            localOffsetToWorld2D(center: center, localX: hw, localZ: hd, yaw: yaw),
            localOffsetToWorld2D(center: center, localX: -hw, localZ: hd, yaw: yaw)
        ]
    }

    /// 使用鞋帶公式（Shoelace Formula）計算 2D 多邊形面積（平方公尺）
    public static func polygonArea(_ points: [Point2D]) -> Double {
        guard points.count >= 3 else { return 0 }
        var sum: Double = 0
        for i in 0..<points.count {
            let p1 = points[i]
            let p2 = points[(i + 1) % points.count]
            sum += Double(p1.x) * Double(p2.z) - Double(p2.x) * Double(p1.z)
        }
        return abs(sum) * 0.5
    }

    /// 判斷 2D 點是否落在旋轉後的矩形內（用於 2D 平面點擊選取物件）
    public static func pointInOrientedRect(
        point: Point2D,
        center: Point2D,
        width: Float,
        depth: Float,
        yaw: Float,
        padding: Float = 0.08
    ) -> Bool {
        let dx = point.x - center.x
        let dz = point.z - center.z
        // 反向旋轉 -yaw 轉回局部座標
        let c = cos(yaw)
        let s = sin(yaw)
        let localX = dx * c - dz * s
        let localZ = dx * s + dz * c
        return abs(localX) <= (width * 0.5 + padding) && abs(localZ) <= (depth * 0.5 + padding)
    }

    /// 計算一組 2D 點的包圍盒
    public static func boundingBox(of points: [Point2D]) -> Bounds2D {
        guard let first = points.first else {
            return Bounds2D(minX: -2, maxX: 2, minZ: -2, maxZ: 2)
        }
        var minX = first.x
        var maxX = first.x
        var minZ = first.z
        var maxZ = first.z
        for p in points.dropFirst() {
            minX = min(minX, p.x)
            maxX = max(maxX, p.x)
            minZ = min(minZ, p.z)
            maxZ = max(maxZ, p.z)
        }
        return Bounds2D(minX: minX, maxX: maxX, minZ: minZ, maxZ: maxZ)
    }

    /// 將弧度正規化到 [-pi, pi]
    public static func normalizeRadians(_ radians: Float) -> Float {
        var r = radians.truncatingRemainder(dividingBy: .pi * 2)
        if r > .pi { r -= .pi * 2 }
        if r < -.pi { r += .pi * 2 }
        return r
    }

    /// 弧度轉角度
    public static func degrees(from radians: Float) -> Float {
        radians * 180.0 / .pi
    }

    /// 角度轉弧度
    public static func radians(from degrees: Float) -> Float {
        degrees * .pi / 180.0
    }
}
