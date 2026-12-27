import SwiftUI
import RoomPlan

/// 將 UIKit RoomCaptureView 封裝給 SwiftUI，並正確處理 NSCoding / @objc Delegate 要求
struct RoomCaptureViewRepresentable: UIViewRepresentable {
    @ObservedObject var manager: RoomScanSessionManager

    func makeUIView(context: Context) -> RoomCaptureView {
        let view = RoomCaptureView(frame: .zero)
        view.delegate = context.coordinator
        view.captureSession.delegate = context.coordinator

        Task { @MainActor in
            manager.attach(captureView: view)
            manager.startScanningRoom()
        }
        return view
    }

    func updateUIView(_ uiView: RoomCaptureView, context: Context) {
        // 避免 SwiftUI 狀態更新造成 RoomCaptureSession 重新啟動
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(manager: manager)
    }

    /// RoomCaptureViewDelegate 繼承自 NSCoding，必須加上明確 @objc 名稱並實作 NSCoding 介面
    @objc(SpaceDraftRoomCaptureCoordinator)
    final class Coordinator: NSObject, RoomCaptureViewDelegate, RoomCaptureSessionDelegate {
        private weak var manager: RoomScanSessionManager?

        init(manager: RoomScanSessionManager) {
            self.manager = manager
            super.init()
        }

        required init?(coder: NSCoder) {
            self.manager = nil
            super.init()
        }

        func encode(with coder: NSCoder) {
            // Delegate 不需要序列化至磁碟
        }

        // MARK: - RoomCaptureViewDelegate

        func captureView(shouldPresent roomDataForProcessing: CapturedRoomData, error: Error?) -> Bool {
            // 回傳 false 改由自訂 RoomBuilder / StructureBuilder 管線接管，以支援連續多房掃描
            return false
        }

        func captureView(didPresent processedResult: CapturedRoom, error: Error?) {
            // 由 RoomCaptureSessionDelegate.didEndWith 統一處理
        }

        // MARK: - RoomCaptureSessionDelegate

        func captureSession(_ session: RoomCaptureSession, didUpdate room: CapturedRoom) {
            Task { @MainActor in
                manager?.handleLiveUpdate(room: room)
            }
        }

        func captureSession(_ session: RoomCaptureSession, didEndWith data: CapturedRoomData, error: Error?) {
            Task { @MainActor in
                manager?.handleSessionEnded(data: data, error: error)
            }
        }
    }
}
