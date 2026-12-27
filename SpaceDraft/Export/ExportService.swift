import Foundation
import SwiftUI
import SceneKit
import UIKit

/// 匯出服務：將最新編輯後的 SpaceProject 輸出為 2D PNG、2D PDF、3D USDZ 或 JSON
@MainActor
enum ExportService {
    enum ExportError: LocalizedError {
        case failedToRenderImage
        case failedToWriteUSDZ

        var errorDescription: String? {
            switch self {
            case .failedToRenderImage: return "無法繪製 2D 設計圖檔"
            case .failedToWriteUSDZ: return "無法輸出 3D USDZ 模型檔案"
            }
        }
    }

    private static func sanitizedFileName(for project: SpaceProject, ext: String) -> URL {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let clean = project.name
            .components(separatedBy: allowed.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "_")
        let stem = clean.isEmpty ? "SpaceDraft_Plan" : clean
        return FileManager.default.temporaryDirectory
            .appendingPathComponent("\(stem).\(ext)")
    }

    /// 匯出高畫質 2D 平面設計圖 PNG
    static func export2DPNG(project: SpaceProject) throws -> URL {
        let exportView = BlueprintExportCardView(project: project)
        let renderer = ImageRenderer(content: exportView)
        renderer.scale = 2.0
        guard let uiImage = renderer.uiImage,
              let pngData = uiImage.pngData() else {
            throw ExportError.failedToRenderImage
        }
        let url = sanitizedFileName(for: project, ext: "png")
        try pngData.write(to: url, options: .atomic)
        return url
    }

    /// 匯出含標題圖框與面積資訊的 2D 設計圖 PDF
    static func export2DPDF(project: SpaceProject) throws -> URL {
        let exportView = BlueprintExportCardView(project: project)
        let renderer = ImageRenderer(content: exportView)
        let url = sanitizedFileName(for: project, ext: "pdf")

        var renderError: Error?
        renderer.render { size, context in
            var mediaBox = CGRect(origin: .zero, size: size)
            guard let pdfContext = CGContext(url as CFURL, mediaBox: &mediaBox, nil) else {
                renderError = ExportError.failedToRenderImage
                return
            }
            pdfContext.beginPDFPage(nil)
            context(pdfContext)
            pdfContext.endPDFPage()
            pdfContext.closePDF()
        }
        if let renderError {
            throw renderError
        }
        return url
    }

    /// 匯出反映最新物件增刪後的 3D USDZ 模型檔（可直接於 iOS QuickLook AR 開啟）
    static func export3DUSDZ(project: SpaceProject, wallStyle: Scene3DBuilder.WallStyle) throws -> URL {
        let scene = Scene3DBuilder.buildScene(
            project: project,
            selectedItemID: nil,
            wallStyle: wallStyle,
            includeCameraAndLights: false
        )
        let url = sanitizedFileName(for: project, ext: "usdz")
        if FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.removeItem(at: url)
        }
        let success = scene.write(to: url, options: nil, delegate: nil, progressHandler: nil)
        guard success else {
            throw ExportError.failedToWriteUSDZ
        }
        return url
    }

    /// 匯出完整結構化 JSON（方便備份或未來跨平台/網頁檢視器使用）
    static func exportJSON(project: SpaceProject) throws -> URL {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(project)
        let url = sanitizedFileName(for: project, ext: "json")
        try data.write(to: url, options: .atomic)
        return url
    }
}

/// 匯出用 2D 專業圖框排版視圖
private struct BlueprintExportCardView: View {
    let project: SpaceProject

    var body: some View {
        VStack(spacing: 0) {
            // 標題列
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(AppTheme.wallStroke)
                    Text("總面積：\(project.areaUnit.formatArea(squareMeters: project.totalAreaSquareMeters))  •  物件數：\(project.activeItems.count)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppTheme.dimensionText)
                }
                Spacer()
                Text("SpaceDraft 2D 設計圖")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(AppTheme.accent)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 20)
            .background(Color.white)

            Divider()

            Canvas { context, size in
                let renderer = FloorPlan2DRenderer(
                    project: project,
                    selectedItemID: nil,
                    showDimensions: true,
                    showGrid: true,
                    showItemLabels: true
                )
                renderer.draw(in: &context, size: size)
            }
            .frame(width: 1120, height: 760)
        }
        .frame(width: 1120)
        .background(Color.white)
    }
}
