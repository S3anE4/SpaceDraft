import SwiftUI
import UIKit
import RoomPlan

/// 使用標準 UIViewController 生命週期封裝 RoomCaptureView（避免 frame == .zero 或尚未加入 Window 即啟動 ARSession 導致閃退）
struct RoomCaptureViewRepresentable: UIViewControllerRepresentable {
    @ObservedObject var manager: RoomScanSessionManager

    func makeUIViewController(context: Context) -> RoomCaptureHostViewController {
        let controller = RoomCaptureHostViewController(manager: manager, coordinator: context.coordinator)
        return controller
    }

    func updateUIViewController(_ uiViewController: RoomCaptureHostViewController, context: Context) {
        // 避免 SwiftUI 狀態更新造成 RoomCaptureSession 重新啟動
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(manager: manager)
    }

    final class RoomCaptureHostViewController: UIViewController {
        private let manager: RoomScanSessionManager
        private let coordinator: Coordinator
        private var roomCaptureView: RoomCaptureView?
        private var hasStartedSession = false

        init(manager: RoomScanSessionManager, coordinator: Coordinator) {
            self.manager = manager
            self.coordinator = coordinator
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black

            let initialFrame = view.bounds.isEmpty ? UIScreen.main.bounds : view.bounds
            let captureView = RoomCaptureView(frame: initialFrame)
            captureView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            captureView.delegate = coordinator
            captureView.captureSession.delegate = coordinator
            view.addSubview(captureView)
            self.roomCaptureView = captureView

            Task { @MainActor in
                manager.attach(captureView: captureView)
            }
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard !hasStartedSession, let captureView = roomCaptureView else { return }
            hasStartedSession = true
            Task { @MainActor in
                manager.attach(captureView: captureView)
                manager.startScanningRoom()
            }
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            if isBeingDismissed {
                roomCaptureView?.captureSession.stop(pauseARSession: true)
            }
        }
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
