import Foundation
import RoomPlan
import Combine

/// 管理即時空間掃描生命週期（支援單一房間與 iOS 17+ 連續多房間整戶合併）
@MainActor
final class RoomScanSessionManager: ObservableObject {
    enum ScanPhase: Equatable {
        case idle
        case scanning
        case processingRoom
        case awaitingNextRoom
        case mergingStructure
        case finished
        case failed(String)
    }

    @Published var phase: ScanPhase = .idle
    @Published var liveWallCount: Int = 0
    @Published var liveObjectCount: Int = 0
    @Published var completedRoomCount: Int = 0
    @Published var statusHint: String = "請緩慢移動鏡頭掃描四周牆面與家具"
    @Published var generatedProject: SpaceProject?

    weak var captureView: RoomCaptureView?

    private var capturedRooms: [CapturedRoom] = []
    private var shouldKeepARSessionAlive = false

    static var isLiDARSupported: Bool {
        RoomCaptureSession.isSupported
    }

    func attach(captureView: RoomCaptureView) {
        self.captureView = captureView
    }

    /// 開始掃描第一間或下一間房間
    func startScanningRoom() {
        guard let captureView else { return }
        var config = RoomCaptureSession.Configuration()
        config.isCoachingEnabled = true
        phase = .scanning
        liveWallCount = 0
        liveObjectCount = 0
        statusHint = completedRoomCount == 0
            ? "緩慢環視牆面、門窗與家具，完成後點擊「完成本間」"
            : "正掃描第 \(completedRoomCount + 1) 間，保持與前一個門廊重疊以自動對齊"
        captureView.captureSession.run(configuration: config)
    }

    /// 結束目前房間掃描，並保留 AR 追蹤準備繼續掃描下一間（多房間整戶模式）
    func finishCurrentRoomAndContinue() {
        guard let captureView, phase == .scanning else { return }
        shouldKeepARSessionAlive = true
        phase = .processingRoom
        statusHint = "正在處理本間空間幾何資料..."
        captureView.captureSession.stop(pauseARSession: false)
    }

    /// 結束掃描並立刻產生最終設計圖（單房或合併全部已掃描房間）
    func finishAllAndBuildProject() {
        guard let captureView else { return }
        if phase == .scanning {
            shouldKeepARSessionAlive = false
            phase = .processingRoom
            statusHint = "正在處理最後一間並生成設計圖..."
            captureView.captureSession.stop(pauseARSession: true)
        } else if phase == .awaitingNextRoom {
            captureView.captureSession.stop(pauseARSession: true)
            Task {
                await buildFinalProject()
            }
        }
    }

    /// 取消掃描並釋放資源
    func cancelScan() {
        captureView?.captureSession.stop(pauseARSession: true)
        capturedRooms.removeAll()
        completedRoomCount = 0
        phase = .idle
    }

    // MARK: - Delegate Callbacks

    func handleLiveUpdate(room: CapturedRoom) {
        liveWallCount = room.walls.count
        liveObjectCount = room.objects.count
    }

    func handleSessionEnded(data: CapturedRoomData, error: Error?) {
        if let error {
            phase = .failed("掃描中斷：\(error.localizedDescription)")
            return
        }

        Task {
            do {
                let builder = RoomBuilder(options: [.beautifyObjects])
                let room = try await builder.capturedRoom(from: data)
                capturedRooms.append(room)
                completedRoomCount = capturedRooms.count

                if shouldKeepARSessionAlive {
                    phase = .awaitingNextRoom
                    statusHint = "已完成 \(completedRoomCount) 間！請走到下一間門口後點「掃描下一間」，或直接「合併生成設計圖」"
                } else {
                    await buildFinalProject()
                }
            } catch {
                phase = .failed("無法建立空間模型：\(error.localizedDescription)")
            }
        }
    }

    private func buildFinalProject() async {
        guard !capturedRooms.isEmpty else {
            phase = .failed("尚未取得有效的掃描房間資料")
            return
        }

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MM/dd HH:mm"
        let timestamp = dateFormatter.string(from: Date())

        if capturedRooms.count == 1, let singleRoom = capturedRooms.first {
            let project = RoomPlanAdapter.makeProject(
                from: singleRoom,
                name: "空間掃描 \(timestamp)"
            )
            generatedProject = project
            phase = .finished
            return
        }

        phase = .mergingStructure
        statusHint = "正在自動對齊合併 \(capturedRooms.count) 個房間成整戶格局..."

        do {
            let structureBuilder = StructureBuilder(options: [.beautifyObjects])
            let structure = try await structureBuilder.capturedStructure(from: capturedRooms)
            let project = RoomPlanAdapter.makeProject(
                from: structure,
                name: "整戶掃描 (\(capturedRooms.count)房) \(timestamp)"
            )
            generatedProject = project
            phase = .finished
        } catch {
            // 若多房座標追蹤遺失導致無法自動對齊，優雅降級回最後一間避免使用者心血白費
            if let fallbackRoom = capturedRooms.last {
                let project = RoomPlanAdapter.makeProject(
                    from: fallbackRoom,
                    name: "空間掃描 \(timestamp)"
                )
                generatedProject = project
                phase = .finished
            } else {
                phase = .failed("多房間合併失敗：\(error.localizedDescription)")
            }
        }
    }
}
