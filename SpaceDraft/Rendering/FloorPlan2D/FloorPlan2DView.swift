import SwiftUI

/// 互動式 2D 平面設計圖視圖（支援縮放、平移、點擊選取物件、直接拖曳移動家具）
struct FloorPlan2DView: View {
    @Binding var project: SpaceProject
    @Binding var selectedItemID: UUID?
    let showDimensions: Bool
    let showGrid: Bool
    let onCommitEdit: () -> Void

    @State private var zoom: CGFloat = 1.0
    @State private var baseZoom: CGFloat = 1.0
    @State private var pan: CGSize = .zero
    @State private var basePan: CGSize = .zero

    @State private var draggingItemID: UUID?
    @State private var dragStartItemCenter: GeometryMath.Point2D?

    var body: some View {
        GeometryReader { geo in
            let renderer = FloorPlan2DRenderer(
                project: project,
                selectedItemID: selectedItemID,
                showDimensions: showDimensions,
                showGrid: showGrid,
                showItemLabels: true
            )

            ZStack(alignment: .bottomTrailing) {
                Canvas { context, size in
                    renderer.draw(in: &context, size: size, zoom: zoom, pan: pan)
                }
                .contentShape(Rectangle())
                .gesture(tapGesture(in: geo.size))
                .simultaneousGesture(dragGesture(in: geo.size))
                .simultaneousGesture(magnificationGesture)

                // 右下角比例與重置視角浮動按鈕
                VStack(spacing: 8) {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            zoom = 1.0
                            baseZoom = 1.0
                            pan = .zero
                            basePan = .zero
                        }
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 38, height: 38)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .accessibilityLabel("重置 2D 視角")

                    // 面積資訊小卡
                    Text(project.areaUnit.formatArea(squareMeters: project.totalAreaSquareMeters))
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                .padding(14)
            }
        }
    }

    // MARK: - Coordinate Helper

    private func viewportTransform(for size: CGSize) -> FloorPlan2DRenderer.ViewportTransform {
        let bounds = project.bounds2D
        let baseScale = FloorPlan2DRenderer.fitScale(for: bounds, in: size)
        return FloorPlan2DRenderer.ViewportTransform(
            scale: baseScale * zoom,
            offset: pan,
            canvasSize: size,
            bounds: bounds
        )
    }

    private func hitTestItem(at screenPoint: CGPoint, in size: CGSize) -> RoomItem? {
        let vt = viewportTransform(for: size)
        let worldPt = vt.screenToWorld(screenPoint)
        // 反向迭代，讓較晚加入（在上層）的物件優先被點中
        for item in project.activeItems.reversed() {
            if GeometryMath.pointInOrientedRect(
                point: worldPt,
                center: item.center2D,
                width: item.dimensions.x,
                depth: item.dimensions.z,
                yaw: item.yaw,
                padding: 0.12
            ) {
                return item
            }
        }
        return nil
    }

    // MARK: - Gestures

    private func tapGesture(in size: CGSize) -> some Gesture {
        SpatialTapGesture()
            .onEnded { value in
                if let hit = hitTestItem(at: value.location, in: size) {
                    selectedItemID = hit.id
                } else {
                    selectedItemID = nil
                }
            }
    }

    private func dragGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                let vt = viewportTransform(for: size)

                if draggingItemID == nil && dragStartItemCenter == nil {
                    // 判斷拖曳起點是否落在目前選中物件上（或是直接按住任一物件拖動）
                    if let hit = hitTestItem(at: value.startLocation, in: size) {
                        selectedItemID = hit.id
                        draggingItemID = hit.id
                        dragStartItemCenter = hit.center2D
                    }
                }

                if let itemID = draggingItemID,
                   let origin = dragStartItemCenter,
                   let idx = project.items.firstIndex(where: { $0.id == itemID }) {
                    let dxMeters = Float(value.translation.width / vt.scale)
                    let dzMeters = Float(value.translation.height / vt.scale)
                    project.items[idx].position.x = origin.x + dxMeters
                    project.items[idx].position.z = origin.z + dzMeters
                } else {
                    pan = CGSize(
                        width: basePan.width + value.translation.width,
                        height: basePan.height + value.translation.height
                    )
                }
            }
            .onEnded { _ in
                if draggingItemID != nil {
                    draggingItemID = nil
                    dragStartItemCenter = nil
                    onCommitEdit()
                } else {
                    basePan = pan
                }
            }
    }

    private var magnificationGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let next = baseZoom * value.magnification
                zoom = min(max(next, 0.45), 6.0)
            }
            .onEnded { _ in
                baseZoom = zoom
            }
    }
}
