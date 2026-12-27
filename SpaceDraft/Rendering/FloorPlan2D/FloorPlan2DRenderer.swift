import SwiftUI

/// 2D 平面設計圖繪製引擎（供互動 Canvas 與 PNG / PDF 匯出共用）
struct FloorPlan2DRenderer {
    struct ViewportTransform {
        let scale: CGFloat
        let offset: CGSize
        let canvasSize: CGSize
        let bounds: GeometryMath.Bounds2D

        /// 世界 2D 座標（公尺）→ 畫布螢幕座標（點）
        func worldToScreen(_ pt: GeometryMath.Point2D) -> CGPoint {
            let cx = canvasSize.width * 0.5 + offset.width
            let cy = canvasSize.height * 0.5 + offset.height
            let sx = cx + CGFloat(pt.x - bounds.centerX) * scale
            let sy = cy + CGFloat(pt.z - bounds.centerZ) * scale
            return CGPoint(x: sx, y: sy)
        }

        /// 畫布螢幕座標（點）→ 世界 2D 座標（公尺）
        func screenToWorld(_ pt: CGPoint) -> GeometryMath.Point2D {
            let cx = canvasSize.width * 0.5 + offset.width
            let cy = canvasSize.height * 0.5 + offset.height
            let wx = Float((pt.x - cx) / scale) + bounds.centerX
            let wz = Float((pt.y - cy) / scale) + bounds.centerZ
            return GeometryMath.Point2D(x: wx, z: wz)
        }
    }

    let project: SpaceProject
    let selectedItemID: UUID?
    let showDimensions: Bool
    let showGrid: Bool
    let showItemLabels: Bool

    static func fitScale(for bounds: GeometryMath.Bounds2D, in size: CGSize, padding: CGFloat = 64) -> CGFloat {
        let usableW = max(80, size.width - padding * 2)
        let usableH = max(80, size.height - padding * 2)
        let sx = usableW / CGFloat(bounds.width)
        let sy = usableH / CGFloat(bounds.depth)
        return max(12, min(sx, sy))
    }

    func draw(
        in context: inout GraphicsContext,
        size: CGSize,
        zoom: CGFloat = 1.0,
        pan: CGSize = .zero
    ) {
        let bounds = project.bounds2D
        let baseScale = Self.fitScale(for: bounds, in: size)
        let transform = ViewportTransform(
            scale: baseScale * zoom,
            offset: pan,
            canvasSize: size,
            bounds: bounds
        )

        // 1. 背景
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(AppTheme.blueprintBgLight))

        // 2. 比例尺方格（0.5m 次格、1.0m 主格）
        if showGrid {
            drawGrid(in: &context, size: size, transform: transform)
        }

        // 3. 地板多邊形
        drawFloors(in: &context, transform: transform)

        // 4. 房間分區名稱與面積
        drawRoomSections(in: &context, transform: transform)

        // 5. 牆面
        drawWalls(in: &context, transform: transform)

        // 6. 門、窗、開口
        drawOpenings(in: &context, transform: transform)
        drawWindows(in: &context, transform: transform)
        drawDoors(in: &context, transform: transform)

        // 7. 空間物件（家具與家電）
        drawItems(in: &context, transform: transform)

        // 8. 牆壁尺寸標註
        if showDimensions {
            drawWallDimensions(in: &context, transform: transform)
        }
    }

    // MARK: - Private Drawing Helpers

    private func drawGrid(
        in context: inout GraphicsContext,
        size: CGSize,
        transform: ViewportTransform
    ) {
        let topLeft = transform.screenToWorld(.zero)
        let bottomRight = transform.screenToWorld(CGPoint(x: size.width, y: size.height))

        let step: Float = 0.5
        let startX = floor(topLeft.x / step) * step
        let endX = ceil(bottomRight.x / step) * step
        let startZ = floor(topLeft.z / step) * step
        let endZ = ceil(bottomRight.z / step) * step

        var minorPath = Path()
        var majorPath = Path()

        var x = startX
        while x <= endX {
            let p1 = transform.worldToScreen(.init(x: x, z: startZ))
            let p2 = transform.worldToScreen(.init(x: x, z: endZ))
            let isMajor = abs(x.truncatingRemainder(dividingBy: 1.0)) < 0.01
            if isMajor {
                majorPath.move(to: p1)
                majorPath.addLine(to: p2)
            } else {
                minorPath.move(to: p1)
                minorPath.addLine(to: p2)
            }
            x += step
        }

        var z = startZ
        while z <= endZ {
            let p1 = transform.worldToScreen(.init(x: startX, z: z))
            let p2 = transform.worldToScreen(.init(x: endX, z: z))
            let isMajor = abs(z.truncatingRemainder(dividingBy: 1.0)) < 0.01
            if isMajor {
                majorPath.move(to: p1)
                majorPath.addLine(to: p2)
            } else {
                minorPath.move(to: p1)
                minorPath.addLine(to: p2)
            }
            z += step
        }

        context.stroke(minorPath, with: .color(AppTheme.blueprintGridLight.opacity(0.45)), lineWidth: 0.5)
        context.stroke(majorPath, with: .color(AppTheme.blueprintGridLight.opacity(0.9)), lineWidth: 1.0)
    }

    private func drawFloors(in context: inout GraphicsContext, transform: ViewportTransform) {
        for floor in project.floors {
            let polygon = floor.polygon2D
            guard polygon.count >= 3 else { continue }
            var path = Path()
            for (index, pt) in polygon.enumerated() {
                let sp = transform.worldToScreen(pt)
                if index == 0 {
                    path.move(to: sp)
                } else {
                    path.addLine(to: sp)
                }
            }
            path.closeSubpath()
            context.fill(path, with: .color(Color.white.opacity(0.92)))
            context.stroke(path, with: .color(Color.gray.opacity(0.18)), lineWidth: 1)
        }
    }

    private func drawRoomSections(in context: inout GraphicsContext, transform: ViewportTransform) {
        for section in project.roomSections {
            let sp = transform.worldToScreen(section.center2D)
            let areaText = project.areaUnit.formatArea(squareMeters: section.areaSquareMeters)
            let title = Text(section.name)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color.black.opacity(0.42))
            let subtitle = Text(areaText)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Color.black.opacity(0.32))

            context.draw(title, at: CGPoint(x: sp.x, y: sp.y - 7), anchor: .center)
            context.draw(subtitle, at: CGPoint(x: sp.x, y: sp.y + 8), anchor: .center)
        }
    }

    private func drawWalls(in context: inout GraphicsContext, transform: ViewportTransform) {
        for wall in project.walls {
            let seg = wall.segmentEndpoints2D
            let p1 = transform.worldToScreen(seg.start)
            let p2 = transform.worldToScreen(seg.end)
            var path = Path()
            path.move(to: p1)
            path.addLine(to: p2)
            let thickness = max(4.0, CGFloat(max(0.10, wall.dimensions.z)) * transform.scale)
            context.stroke(
                path,
                with: .color(AppTheme.wallStroke),
                style: StrokeStyle(lineWidth: thickness, lineCap: .square, lineJoin: .miter)
            )
        }
    }

    private func drawOpenings(in context: inout GraphicsContext, transform: ViewportTransform) {
        for opening in project.openings {
            let seg = opening.segmentEndpoints2D
            let p1 = transform.worldToScreen(seg.start)
            let p2 = transform.worldToScreen(seg.end)
            var clearPath = Path()
            clearPath.move(to: p1)
            clearPath.addLine(to: p2)
            context.stroke(clearPath, with: .color(Color.white), lineWidth: max(5, CGFloat(opening.dimensions.z) * transform.scale))
            context.stroke(
                clearPath,
                with: .color(Color.gray.opacity(0.6)),
                style: StrokeStyle(lineWidth: 1.5, dash: [4, 4])
            )
        }
    }

    private func drawWindows(in context: inout GraphicsContext, transform: ViewportTransform) {
        for window in project.windows {
            let seg = window.segmentEndpoints2D
            let p1 = transform.worldToScreen(seg.start)
            let p2 = transform.worldToScreen(seg.end)
            var path = Path()
            path.move(to: p1)
            path.addLine(to: p2)

            let outerWidth = max(6.0, CGFloat(max(0.12, window.dimensions.z)) * transform.scale)
            context.stroke(path, with: .color(Color.white), lineWidth: outerWidth)
            context.stroke(path, with: .color(AppTheme.windowStroke), lineWidth: max(2.0, outerWidth * 0.45))
        }
    }

    private func drawDoors(in context: inout GraphicsContext, transform: ViewportTransform) {
        for door in project.doors {
            let seg = door.segmentEndpoints2D
            let p1 = transform.worldToScreen(seg.start)
            let p2 = transform.worldToScreen(seg.end)

            // 清空牆線開口
            var gap = Path()
            gap.move(to: p1)
            gap.addLine(to: p2)
            let gapWidth = max(6.0, CGFloat(max(0.14, door.dimensions.z)) * transform.scale)
            context.stroke(gap, with: .color(Color.white), lineWidth: gapWidth)

            // 繪製經典建築 90 度開門弧線與門片
            let dx = p2.x - p1.x
            let dy = p2.y - p1.y
            let radius = hypot(dx, dy)
            let startAngle = atan2(dy, dx)
            let endAngle = startAngle - .pi / 2

            var leaf = Path()
            leaf.move(to: p1)
            leaf.addLine(to: CGPoint(x: p1.x + cos(endAngle) * radius, y: p1.y + sin(endAngle) * radius))
            context.stroke(leaf, with: .color(AppTheme.doorStroke), lineWidth: 2.5)

            var arc = Path()
            arc.addArc(
                center: p1,
                radius: radius,
                startAngle: .radians(Double(startAngle)),
                endAngle: .radians(Double(endAngle)),
                clockwise: true
            )
            context.stroke(
                arc,
                with: .color(AppTheme.doorStroke.opacity(0.65)),
                style: StrokeStyle(lineWidth: 1.2, dash: [3, 3])
            )
        }
    }

    private func drawItems(in context: inout GraphicsContext, transform: ViewportTransform) {
        for item in project.activeItems {
            let center = transform.worldToScreen(item.center2D)
            let width = max(10, CGFloat(item.dimensions.x) * transform.scale)
            let depth = max(10, CGFloat(item.dimensions.z) * transform.scale)
            let isSelected = (item.id == selectedItemID)
            let baseColor = AppTheme.color(fromHex: item.colorHex)

            context.drawLayer { layer in
                layer.translateBy(x: center.x, y: center.y)
                layer.rotate(by: .radians(-Double(item.yaw)))

                let rect = CGRect(x: -width * 0.5, y: -depth * 0.5, width: width, height: depth)

                if item.category == .plant {
                    let circle = Path(ellipseIn: rect)
                    layer.fill(circle, with: .color(baseColor.opacity(0.32)))
                    layer.stroke(circle, with: .color(isSelected ? AppTheme.selectionHighlight : baseColor), lineWidth: isSelected ? 2.8 : 1.5)
                } else {
                    let rounded = Path(roundedRect: rect, cornerRadius: 4)
                    layer.fill(rounded, with: .color(baseColor.opacity(isSelected ? 0.34 : 0.22)))
                    layer.stroke(
                        rounded,
                        with: .color(isSelected ? AppTheme.selectionHighlight : baseColor.opacity(0.9)),
                        lineWidth: isSelected ? 2.8 : 1.5
                    )

                    // 依家具類別加上建築圖例細節線
                    drawCategoryDetail(in: &layer, category: item.category, rect: rect, color: baseColor)
                }

                // 選中時繪製朝向指示箭頭
                if isSelected {
                    var arrow = Path()
                    arrow.move(to: CGPoint(x: 0, y: -depth * 0.5 - 4))
                    arrow.addLine(to: CGPoint(x: -5, y: -depth * 0.5 - 11))
                    arrow.addLine(to: CGPoint(x: 5, y: -depth * 0.5 - 11))
                    arrow.closeSubpath()
                    layer.fill(arrow, with: .color(AppTheme.selectionHighlight))
                }
            }

            // 繪製物件名稱（保持水平閱讀）
            if showItemLabels && width >= 22 {
                let label = Text(item.displayName)
                    .font(.system(size: isSelected ? 11 : 9.5, weight: isSelected ? .bold : .medium))
                    .foregroundColor(isSelected ? AppTheme.selectionHighlight : Color.black.opacity(0.75))
                context.draw(label, at: center, anchor: .center)
            }
        }
    }

    private func drawCategoryDetail(
        in context: inout GraphicsContext,
        category: RoomItem.Category,
        rect: CGRect,
        color: Color
    ) {
        var detail = Path()
        switch category {
        case .bed:
            // 床頭與枕頭線
            let pillowH = rect.height * 0.22
            let pillowW = rect.width * 0.36
            let yTop = rect.minY + 4
            detail.addRoundedRect(
                in: CGRect(x: rect.minX + rect.width * 0.08, y: yTop, width: pillowW, height: pillowH),
                cornerSize: CGSize(width: 2, height: 2)
            )
            detail.addRoundedRect(
                in: CGRect(x: rect.maxX - rect.width * 0.08 - pillowW, y: yTop, width: pillowW, height: pillowH),
                cornerSize: CGSize(width: 2, height: 2)
            )
            let quiltY = rect.minY + rect.height * 0.40
            detail.move(to: CGPoint(x: rect.minX, y: quiltY))
            detail.addLine(to: CGPoint(x: rect.maxX, y: quiltY))
        case .sofa:
            // 沙發背靠與左右扶手
            let backY = rect.minY + rect.height * 0.25
            detail.move(to: CGPoint(x: rect.minX, y: backY))
            detail.addLine(to: CGPoint(x: rect.maxX, y: backY))
            let armW = rect.width * 0.10
            detail.move(to: CGPoint(x: rect.minX + armW, y: backY))
            detail.addLine(to: CGPoint(x: rect.minX + armW, y: rect.maxY))
            detail.move(to: CGPoint(x: rect.maxX - armW, y: backY))
            detail.addLine(to: CGPoint(x: rect.maxX - armW, y: rect.maxY))
        case .toilet:
            let tankY = rect.minY + rect.height * 0.30
            detail.move(to: CGPoint(x: rect.minX, y: tankY))
            detail.addLine(to: CGPoint(x: rect.maxX, y: tankY))
        case .bathtub:
            let inset = rect.insetBy(dx: min(6, rect.width * 0.12), dy: min(6, rect.height * 0.15))
            detail.addRoundedRect(in: inset, cornerSize: CGSize(width: 6, height: 6))
        default:
            return
        }
        context.stroke(detail, with: .color(color.opacity(0.75)), lineWidth: 1.0)
    }

    private func drawWallDimensions(in context: inout GraphicsContext, transform: ViewportTransform) {
        for wall in project.walls where wall.lengthMeters >= 0.45 {
            let seg = wall.segmentEndpoints2D
            let p1 = transform.worldToScreen(seg.start)
            let p2 = transform.worldToScreen(seg.end)
            let screenLen = hypot(p2.x - p1.x, p2.y - p1.y)
            guard screenLen >= 34 else { continue }

            let mid = CGPoint(x: (p1.x + p2.x) * 0.5, y: (p1.y + p2.y) * 0.5)
            // 法線方向偏移，讓數字不蓋住牆線
            let nx = -(p2.y - p1.y) / screenLen
            let ny = (p2.x - p1.x) / screenLen
            let labelPos = CGPoint(x: mid.x + nx * 14, y: mid.y + ny * 14)

            let formatted = project.measurementUnit.formatLength(meters: wall.lengthMeters)
            let resolved = context.resolve(
                Text(formatted)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(AppTheme.dimensionText)
            )
            let textSize = resolved.measure(in: CGSize(width: 120, height: 30))
            let badgeRect = CGRect(
                x: labelPos.x - textSize.width * 0.5 - 4,
                y: labelPos.y - textSize.height * 0.5 - 2,
                width: textSize.width + 8,
                height: textSize.height + 4
            )
            context.fill(
                Path(roundedRect: badgeRect, cornerRadius: 4),
                with: .color(Color.white.opacity(0.88))
            )
            context.stroke(
                Path(roundedRect: badgeRect, cornerRadius: 4),
                with: .color(AppTheme.blueprintGridLight),
                lineWidth: 0.7
            )
            context.draw(resolved, at: labelPos, anchor: .center)
        }
    }
}
