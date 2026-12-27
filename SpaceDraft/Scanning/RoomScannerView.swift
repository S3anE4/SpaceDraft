import SwiftUI
import UIKit
import RoomPlan
import AVFoundation

/// 全螢幕即時 LiDAR 空間掃描介面
struct RoomScannerView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var manager = RoomScanSessionManager()
    @State private var cameraAuthStatus: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)

    let onProjectCreated: (SpaceProject) -> Void

    var body: some View {
        ZStack {
            if !RoomScanSessionManager.isLiDARSupported {
                unsupportedDeviceView
            } else if cameraAuthStatus == .authorized {
                RoomCaptureViewRepresentable(manager: manager)
                    .ignoresSafeArea()
                scannerOverlay
            } else if cameraAuthStatus == .notDetermined {
                cameraPermissionRequestView
            } else {
                cameraPermissionDeniedView
            }
        }
        .task {
            if RoomScanSessionManager.isLiDARSupported && cameraAuthStatus == .notDetermined {
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                cameraAuthStatus = granted ? .authorized : .denied
            }
        }
        .onChange(of: manager.generatedProject) { _, newProject in
            if let project = newProject {
                onProjectCreated(project)
                dismiss()
            }
        }
        .onDisappear {
            if manager.phase != .finished {
                manager.cancelScan()
            }
        }
    }

    private var cameraPermissionRequestView: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("正在請求相機與 LiDAR 權限...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }

    private var cameraPermissionDeniedView: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.fill")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
            Text("尚未允許相機權限")
                .font(.title3.bold())
            Text("SpaceDraft 需要使用相機與 LiDAR 掃描儀來量測空間。請前往 iPhone「設定 → SpaceDraft」開啟相機權限。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            HStack(spacing: 12) {
                Button("返回") { dismiss() }
                    .buttonStyle(.bordered)
                Button("前往設定") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }

    private var scannerOverlay: some View {
        VStack {
            // 頂部狀態列
            HStack(alignment: .center) {
                Button {
                    manager.cancelScan()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(.ultraThinMaterial, in: Circle())
                }

                Spacer()

                HStack(spacing: 12) {
                    Label("\(manager.liveWallCount) 牆面", systemImage: "square.split.2x2")
                    Label("\(manager.liveObjectCount) 物件", systemImage: "sofa.fill")
                    if manager.completedRoomCount > 0 {
                        Label("已掃 \(manager.completedRoomCount) 間", systemImage: "house.fill")
                            .foregroundStyle(.green)
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.black.opacity(0.55), in: Capsule())

                Spacer()

                Color.clear.frame(width: 40, height: 40)
            }
            .padding(.horizontal)
            .padding(.top, 12)

            // 導引提示條
            Text(manager.statusHint)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
                .padding(.top, 8)

            Spacer()

            // 底部控制面板
            bottomControls
                .padding(.horizontal)
                .padding(.bottom, 24)
        }
    }

    @ViewBuilder
    private var bottomControls: some View {
        switch manager.phase {
        case .scanning:
            HStack(spacing: 12) {
                Button {
                    manager.finishCurrentRoomAndContinue()
                } label: {
                    Label("掃完本間・繼續下一間", systemImage: "plus.rectangle.on.rectangle")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.white)
                }

                Button {
                    manager.finishAllAndBuildProject()
                } label: {
                    Label("完成並產圖", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.white)
                }
            }

        case .awaitingNextRoom:
            HStack(spacing: 12) {
                Button {
                    manager.startScanningRoom()
                } label: {
                    Label("開始掃描第 \(manager.completedRoomCount + 1) 間", systemImage: "camera.viewfinder")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(.white, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.black)
                }

                Button {
                    manager.finishAllAndBuildProject()
                } label: {
                    Label("合併產生整戶圖", systemImage: "sparkles")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.white)
                }
            }

        case .processingRoom, .mergingStructure:
            HStack(spacing: 12) {
                ProgressView()
                    .tint(.white)
                Text(manager.phase == .mergingStructure ? "正在對齊合併多房間格局..." : "正在計算空間尺寸與物件...")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(.black.opacity(0.75), in: Capsule())

        case .failed(let message):
            VStack(spacing: 12) {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                HStack(spacing: 12) {
                    Button("重新掃描") {
                        manager.startScanningRoom()
                    }
                    .buttonStyle(.borderedProminent)

                    Button("關閉") {
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)
                }
            }
            .padding()
            .background(.black.opacity(0.8), in: RoundedRectangle(cornerRadius: 16))

        case .idle, .finished:
            EmptyView()
        }
    }

    private var unsupportedDeviceView: some View {
        VStack(spacing: 20) {
            Image(systemName: "arkit")
                .font(.system(size: 56))
                .foregroundStyle(AppTheme.accent)
            Text("此裝置不支援 LiDAR 即時掃描")
                .font(.title3.bold())
            Text("即時空間掃描需要配備 LiDAR 掃描儀的 iPhone Pro（如 iPhone 17 Pro Max）或 iPad Pro。\n\n您仍可回到首頁開啟「範例空間」體驗完整的 2D/3D 設計圖渲染、物件移除與新增功能。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("返回首頁") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
