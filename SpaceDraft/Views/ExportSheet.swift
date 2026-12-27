import SwiftUI

/// 匯出與分享面板（支援 2D PNG、2D PDF、編輯後 3D USDZ、JSON 資料）
struct ExportSheet: View {
    @Environment(\.dismiss) private var dismiss

    let project: SpaceProject
    let wallStyle: Scene3DBuilder.WallStyle

    @State private var exportedURL: URL?
    @State private var exportedLabel: String = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                Section("選擇輸出格式") {
                    exportOptionButton(
                        title: "2D 高畫質平面圖 (PNG)",
                        subtitle: "含牆壁尺寸標註、房間名稱與總面積",
                        icon: "photo.fill",
                        tint: .blue
                    ) {
                        generate(label: "2D 平面圖 PNG") {
                            try ExportService.export2DPNG(project: project)
                        }
                    }

                    exportOptionButton(
                        title: "2D 設計圖面 (PDF)",
                        subtitle: "適合列印、報價單與給設計師／房仲使用",
                        icon: "doc.richtext.fill",
                        tint: .red
                    ) {
                        generate(label: "2D 設計圖 PDF") {
                            try ExportService.export2DPDF(project: project)
                        }
                    }

                    exportOptionButton(
                        title: "3D 空間模型 (USDZ)",
                        subtitle: "反映目前增刪後的最新家具配置，支援 iPhone AR 預覽",
                        icon: "cube.fill",
                        tint: .purple
                    ) {
                        generate(label: "3D 模型 USDZ") {
                            try ExportService.export3DUSDZ(project: project, wallStyle: wallStyle)
                        }
                    }

                    exportOptionButton(
                        title: "結構化專案檔 (JSON)",
                        subtitle: "完整空間座標與物件資料，可備份或串接其他工具",
                        icon: "curlybraces",
                        tint: .teal
                    ) {
                        generate(label: "專案資料 JSON") {
                            try ExportService.exportJSON(project: project)
                        }
                    }
                }

                if let url = exportedURL {
                    Section("檔案已就緒") {
                        ShareLink(item: url) {
                            Label("分享或儲存「\(exportedLabel)」", systemImage: "square.and.arrow.up.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle("匯出設計圖")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func exportOptionButton(
        title: String,
        subtitle: String,
        icon: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(tint)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func generate(label: String, action: () throws -> URL) {
        errorMessage = nil
        do {
            exportedURL = try action()
            exportedLabel = label
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
