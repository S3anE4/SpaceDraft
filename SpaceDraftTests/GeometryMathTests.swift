import XCTest
import simd
@testable import SpaceDraft

final class GeometryMathTests: XCTestCase {
    func testExtractPositionAndYawFromRotationYMatrix() {
        let angle: Float = .pi / 3.0 // 60 degrees
        let c = cos(angle)
        let s = sin(angle)

        // 右手座標系繞 Y 軸旋轉矩陣 + 平移 (2.5, 1.0, -3.2)
        let transform = simd_float4x4(
            SIMD4<Float>(c, 0, -s, 0),
            SIMD4<Float>(0, 1, 0, 0),
            SIMD4<Float>(s, 0, c, 0),
            SIMD4<Float>(2.5, 1.0, -3.2, 1)
        )

        let pos = GeometryMath.extractPosition(from: transform)
        let yaw = GeometryMath.extractYaw(from: transform)

        XCTAssertEqual(pos.x, 2.5, accuracy: 0.0001)
        XCTAssertEqual(pos.y, 1.0, accuracy: 0.0001)
        XCTAssertEqual(pos.z, -3.2, accuracy: 0.0001)
        XCTAssertEqual(yaw, angle, accuracy: 0.0001)
    }

    func testPolygonAreaAndPingConversion() {
        // 5m x 6m 矩形 = 30 m²
        let rect: [GeometryMath.Point2D] = [
            .init(x: 0, z: 0),
            .init(x: 5, z: 0),
            .init(x: 5, z: 6),
            .init(x: 0, z: 6)
        ]
        let area = GeometryMath.polygonArea(rect)
        XCTAssertEqual(area, 30.0, accuracy: 0.0001)

        let pingFormatted = AreaUnit.ping.formatArea(squareMeters: area)
        XCTAssertEqual(pingFormatted, "9.08 坪")
    }

    func testPointInOrientedRectHitTest() {
        let center = GeometryMath.Point2D(x: 1.0, z: 2.0)
        // 旋轉 90 度：原寬 2.0 沿 Z 軸、原深 1.0 沿 X 軸
        let hitInside = GeometryMath.pointInOrientedRect(
            point: .init(x: 1.0, z: 2.8),
            center: center,
            width: 2.0,
            depth: 1.0,
            yaw: .pi / 2,
            padding: 0.0
        )
        let hitOutside = GeometryMath.pointInOrientedRect(
            point: .init(x: 1.8, z: 2.0),
            center: center,
            width: 2.0,
            depth: 1.0,
            yaw: .pi / 2,
            padding: 0.0
        )

        XCTAssertTrue(hitInside)
        XCTAssertFalse(hitOutside)
    }
}
