import XCTest
@testable import SpaceDraft

final class SpaceProjectTests: XCTestCase {
    func testDemoProjectHasExpectedAreaAndItems() {
        let demo = DemoProjectFactory.makeSampleApartment()
        XCTAssertTrue(demo.isDemo)
        XCTAssertEqual(demo.totalAreaSquareMeters, 48.0, accuracy: 0.01)
        XCTAssertGreaterThanOrEqual(demo.walls.count, 6)
        XCTAssertGreaterThanOrEqual(demo.activeItems.count, 10)
    }

    func testRemoveAndRestoreScannedItemVsDeleteCustomItem() {
        var project = DemoProjectFactory.makeSampleApartment()
        let initialCount = project.activeItems.count

        // 移除掃描辨識物件 -> 採軟刪除，可還原
        guard let scanned = project.activeItems.first(where: { $0.origin == .scanned }) else {
            XCTFail("Demo project should contain scanned items")
            return
        }
        project.removeItem(id: scanned.id)
        XCTAssertEqual(project.activeItems.count, initialCount - 1)
        XCTAssertEqual(project.removedScannedItems.count, 1)

        // 還原掃描物件
        project.restoreItem(id: scanned.id)
        XCTAssertEqual(project.activeItems.count, initialCount)
        XCTAssertTrue(project.removedScannedItems.isEmpty)

        // 新增自訂物件並移除 -> 徹底刪除
        let added = project.addCustomItem(category: .airConditioner, customName: "客廳冷氣")
        XCTAssertEqual(project.activeItems.count, initialCount + 1)
        XCTAssertEqual(added.origin, .userAdded)

        project.removeItem(id: added.id)
        XCTAssertEqual(project.activeItems.count, initialCount)
        XCTAssertFalse(project.items.contains(where: { $0.id == added.id }))
    }

    func testProjectCodableRoundTrip() throws {
        let original = DemoProjectFactory.makeSampleApartment()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(original)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(SpaceProject.self, from: data)

        XCTAssertEqual(decoded.id, original.id)
        XCTAssertEqual(decoded.name, original.name)
        XCTAssertEqual(decoded.surfaces.count, original.surfaces.count)
        XCTAssertEqual(decoded.items.count, original.items.count)
        XCTAssertEqual(decoded.totalAreaSquareMeters, original.totalAreaSquareMeters, accuracy: 0.001)
    }
}
