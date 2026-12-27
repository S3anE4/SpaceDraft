import Foundation
import SceneKit
import UIKit

/// 3D 空間模型建構引擎（建構建築結構與具辨識度之組合幾何家具，支援即時同步增刪與匯出 USDZ）
enum Scene3DBuilder {
    static let contentRootNodeName = "SpaceDraftContentRoot"
    static let itemNodePrefix = "item_"

    /// 牆壁顯示模式
    enum WallStyle: String, CaseIterable, Identifiable {
        case cutaway = "剖面矮牆"
        case fullHeight = "全高實景"

        var id: String { rawValue }
    }

    /// 建立完整可渲染或可匯出 USDZ 的 SCNScene
    static func buildScene(
        project: SpaceProject,
        selectedItemID: UUID?,
        wallStyle: WallStyle,
        includeCameraAndLights: Bool = true
    ) -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor(red: 0.94, green: 0.96, blue: 0.98, alpha: 1.0)

        let contentRoot = buildContentNode(
            project: project,
            selectedItemID: selectedItemID,
            wallStyle: wallStyle
        )
        scene.rootNode.addChildNode(contentRoot)

        if includeCameraAndLights {
            addLighting(to: scene.rootNode)
            addDefaultCamera(to: scene.rootNode, bounds: project.bounds2D)
        }

        return scene
    }

    /// 只重建內容節點樹（讓 Scene3DView 在物件增刪改時無縫刷新，完全保留使用者相機視角）
    static func buildContentNode(
        project: SpaceProject,
        selectedItemID: UUID?,
        wallStyle: WallStyle
    ) -> SCNNode {
        let root = SCNNode()
        root.name = contentRootNodeName

        let bounds = project.bounds2D
        let centerX = bounds.centerX
        let centerZ = bounds.centerZ
        let floorY = project.baseFloorY

        // 將模型置中於世界原點，確保軌道相機繞房間中心旋轉
        let modelContainer = SCNNode()
        modelContainer.position = SCNVector3(-centerX, -floorY, -centerZ)
        root.addChildNode(modelContainer)

        // 1. 基準展示底座地板
        addFloorSurfaces(project: project, to: modelContainer)

        // 2. 牆面、門、窗
        addWallsAndOpenings(project: project, wallStyle: wallStyle, to: modelContainer)

        // 3. 空間物件（只渲染未移除的 activeItems）
        for item in project.activeItems {
            let isSelected = (item.id == selectedItemID)
            let node = buildItemNode(item: item, isSelected: isSelected)
            modelContainer.addChildNode(node)
        }

        return root
    }

    /// 從被點擊的 SCNNode 往上尋找對應的 RoomItem UUID
    static func itemID(from hitNode: SCNNode) -> UUID? {
        var current: SCNNode? = hitNode
        while let node = current {
            if let name = node.name, name.hasPrefix(itemNodePrefix) {
                let uuidString = String(name.dropFirst(itemNodePrefix.count))
                return UUID(uuidString: uuidString)
            }
            current = node.parent
        }
        return nil
    }

    // MARK: - Lighting & Camera

    private static func addLighting(to root: SCNNode) {
        // 柔和環境光
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 520
        ambient.color = UIColor(white: 0.96, alpha: 1.0)
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        root.addChildNode(ambientNode)

        // 主方向光（模擬自然採光）
        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.intensity = 720
        keyLight.castsShadow = true
        keyLight.shadowMode = .deferred
        keyLight.shadowRadius = 4
        keyLight.shadowColor = UIColor.black.withAlphaComponent(0.22)
        let keyNode = SCNNode()
        keyNode.light = keyLight
        keyNode.eulerAngles = SCNVector3(-Float.pi / 3, Float.pi / 5, 0)
        root.addChildNode(keyNode)

        // 補光（消除暗面死黑）
        let fillLight = SCNLight()
        fillLight.type = .directional
        fillLight.intensity = 280
        fillLight.color = UIColor(red: 0.92, green: 0.96, blue: 1.0, alpha: 1.0)
        let fillNode = SCNNode()
        fillNode.light = fillLight
        fillNode.eulerAngles = SCNVector3(-Float.pi / 4, -Float.pi * 0.75, 0)
        root.addChildNode(fillNode)
    }

    private static func addDefaultCamera(to root: SCNNode, bounds: GeometryMath.Bounds2D) {
        let camera = SCNCamera()
        camera.zNear = 0.05
        camera.zFar = 200
        camera.fieldOfView = 48

        let span = max(bounds.width, bounds.depth, 3.0)
        let cameraNode = SCNNode()
        cameraNode.name = "DefaultOrbitCamera"
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(span * 0.72, span * 0.88, span * 0.92)
        cameraNode.look(at: SCNVector3(0, 0.5, 0))
        root.addChildNode(cameraNode)
    }

    // MARK: - Architecture Geometry

    private static func addFloorSurfaces(project: SpaceProject, to parent: SCNNode) {
        let floorMaterial = SCNMaterial()
        floorMaterial.diffuse.contents = UIColor(red: 0.93, green: 0.91, blue: 0.87, alpha: 1.0)
        floorMaterial.roughness.contents = 0.85

        let bounds = project.bounds2D
        let pad: Float = 0.35
        let basePlane = SCNBox(
            width: CGFloat(bounds.width + pad * 2),
            height: 0.04,
            length: CGFloat(bounds.depth + pad * 2),
            chamferRadius: 0.01
        )
        basePlane.materials = [floorMaterial]
        let baseNode = SCNNode(geometry: basePlane)
        baseNode.position = SCNVector3(bounds.centerX, project.baseFloorY - 0.02, bounds.centerZ)
        parent.addChildNode(baseNode)
    }

    private static func addWallsAndOpenings(
        project: SpaceProject,
        wallStyle: WallStyle,
        to parent: SCNNode
    ) {
        let wallMat = SCNMaterial()
        wallMat.diffuse.contents = UIColor(red: 0.97, green: 0.97, blue: 0.98, alpha: 1.0)
        wallMat.roughness.contents = 0.9

        let wallTopMat = SCNMaterial()
        wallTopMat.diffuse.contents = UIColor(red: 0.78, green: 0.82, blue: 0.87, alpha: 1.0)

        for wall in project.walls {
            let fullH = max(0.5, wall.dimensions.y)
            let renderH: Float = (wallStyle == .cutaway) ? min(fullH, 1.15) : fullH
            let thickness = max(0.10, wall.dimensions.z)

            let box = SCNBox(
                width: CGFloat(max(0.05, wall.dimensions.x)),
                height: CGFloat(renderH),
                length: CGFloat(thickness),
                chamferRadius: 0.008
            )
            // SCNBox 6 個面順序：front, right, back, left, top, bottom
            box.materials = [wallMat, wallMat, wallMat, wallMat, wallTopMat, wallMat]

            let node = SCNNode(geometry: box)
            let bottomY = wall.position.y - fullH * 0.5
            node.position = SCNVector3(wall.position.x, bottomY + renderH * 0.5, wall.position.z)
            node.eulerAngles = SCNVector3(0, wall.yaw, 0)
            parent.addChildNode(node)
        }

        // 門
        let doorMat = SCNMaterial()
        doorMat.diffuse.contents = UIColor(red: 0.76, green: 0.54, blue: 0.34, alpha: 0.92)
        for door in project.doors {
            let fullH = max(0.5, door.dimensions.y)
            let renderH: Float = (wallStyle == .cutaway) ? min(fullH, 1.16) : fullH
            let box = SCNBox(
                width: CGFloat(max(0.2, door.dimensions.x)),
                height: CGFloat(renderH),
                length: CGFloat(max(0.14, door.dimensions.z + 0.02)),
                chamferRadius: 0.005
            )
            box.materials = [doorMat]
            let node = SCNNode(geometry: box)
            let bottomY = door.position.y - fullH * 0.5
            node.position = SCNVector3(door.position.x, bottomY + renderH * 0.5, door.position.z)
            node.eulerAngles = SCNVector3(0, door.yaw, 0)
            parent.addChildNode(node)
        }

        // 窗戶（半透明藍玻璃質感）
        let windowMat = SCNMaterial()
        windowMat.diffuse.contents = UIColor(red: 0.45, green: 0.78, blue: 0.98, alpha: 0.58)
        windowMat.specular.contents = UIColor.white
        for window in project.windows {
            let fullH = max(0.3, window.dimensions.y)
            let bottomY = window.position.y - fullH * 0.5
            let maxTopY: Float = (wallStyle == .cutaway) ? (project.baseFloorY + 1.16) : (bottomY + fullH)
            let clampedBottomY = min(bottomY, maxTopY - 0.25)
            let renderH = max(0.22, maxTopY - clampedBottomY)

            let box = SCNBox(
                width: CGFloat(max(0.2, window.dimensions.x)),
                height: CGFloat(renderH),
                length: CGFloat(max(0.16, window.dimensions.z + 0.03)),
                chamferRadius: 0.005
            )
            box.materials = [windowMat]
            let node = SCNNode(geometry: box)
            node.position = SCNVector3(window.position.x, clampedBottomY + renderH * 0.5, window.position.z)
            node.eulerAngles = SCNVector3(0, window.yaw, 0)
            parent.addChildNode(node)
        }
    }

    // MARK: - Procedural Furniture Models

    private static func buildItemNode(item: RoomItem, isSelected: Bool) -> SCNNode {
        let container = SCNNode()
        container.name = "\(itemNodePrefix)\(item.id.uuidString)"
        container.position = SCNVector3(item.position.x, item.position.y, item.position.z)
        container.eulerAngles = SCNVector3(0, item.yaw, 0)

        let w = CGFloat(max(0.08, item.dimensions.x))
        let h = CGFloat(max(0.08, item.dimensions.y))
        let d = CGFloat(max(0.08, item.dimensions.z))

        let mainColor = AppTheme.uiColor(fromHex: item.colorHex)
        let primaryMat = makeMaterial(color: mainColor, isSelected: isSelected)
        let accentMat = makeMaterial(color: mainColor.withAlphaComponent(0.85), isSelected: isSelected)
        let whiteMat = makeMaterial(color: UIColor(white: 0.96, alpha: 1.0), isSelected: isSelected)
        let darkMat = makeMaterial(color: UIColor(white: 0.22, alpha: 1.0), isSelected: isSelected)

        switch item.category {
        case .sofa:
            // 座墊
            let seatH = h * 0.48
            let seat = SCNBox(width: w, height: seatH, length: d, chamferRadius: 0.04)
            seat.materials = [primaryMat]
            let seatNode = SCNNode(geometry: seat)
            seatNode.position = SCNVector3(0, Float(-h * 0.5 + seatH * 0.5), 0)
            container.addChildNode(seatNode)

            // 靠背
            let backD = d * 0.26
            let backH = h * 0.56
            let back = SCNBox(width: w, height: backH, length: backD, chamferRadius: 0.04)
            back.materials = [accentMat]
            let backNode = SCNNode(geometry: back)
            backNode.position = SCNVector3(0, Float(-h * 0.5 + seatH + backH * 0.42), Float(-d * 0.5 + backD * 0.5))
            container.addChildNode(backNode)

            // 左右扶手
            let armW = min(w * 0.12, 0.22)
            let armH = h * 0.68
            for side in [-1.0, 1.0] {
                let arm = SCNBox(width: armW, height: armH, length: d, chamferRadius: 0.03)
                arm.materials = [accentMat]
                let armNode = SCNNode(geometry: arm)
                armNode.position = SCNVector3(Float(side) * Float(w * 0.5 - armW * 0.5), Float(-h * 0.5 + armH * 0.5), 0)
                container.addChildNode(armNode)
            }

        case .bed:
            // 床架底座
            let frameH = h * 0.42
            let frame = SCNBox(width: w, height: frameH, length: d, chamferRadius: 0.02)
            frame.materials = [primaryMat]
            let frameNode = SCNNode(geometry: frame)
            frameNode.position = SCNVector3(0, Float(-h * 0.5 + frameH * 0.5), 0)
            container.addChildNode(frameNode)

            // 床墊
            let matH = h * 0.46
            let mattress = SCNBox(width: w * 0.96, height: matH, length: d * 0.95, chamferRadius: 0.04)
            mattress.materials = [whiteMat]
            let matNode = SCNNode(geometry: mattress)
            matNode.position = SCNVector3(0, Float(-h * 0.5 + frameH + matH * 0.5), 0)
            container.addChildNode(matNode)

            // 床頭板
            let headH = max(h * 1.45, 0.85)
            let headD: CGFloat = 0.08
            let head = SCNBox(width: w, height: headH, length: headD, chamferRadius: 0.02)
            head.materials = [primaryMat]
            let headNode = SCNNode(geometry: head)
            headNode.position = SCNVector3(0, Float(-h * 0.5 + headH * 0.5), Float(-d * 0.5 + headD * 0.5))
            container.addChildNode(headNode)

            // 雙枕頭
            let pW = w * 0.36
            let pH: CGFloat = 0.12
            let pD = min(d * 0.22, 0.42)
            for side in [-1.0, 1.0] {
                let pillow = SCNBox(width: pW, height: pH, length: pD, chamferRadius: 0.04)
                pillow.materials = [accentMat]
                let pNode = SCNNode(geometry: pillow)
                pNode.position = SCNVector3(
                    Float(side) * Float(w * 0.22),
                    Float(-h * 0.5 + frameH + matH + pH * 0.5),
                    Float(-d * 0.5 + headD + pD * 0.65)
                )
                container.addChildNode(pNode)
            }

        case .table, .desk:
            // 桌面
            let topH = min(h * 0.12, 0.06)
            let top = SCNBox(width: w, height: topH, length: d, chamferRadius: 0.015)
            top.materials = [primaryMat]
            let topNode = SCNNode(geometry: top)
            topNode.position = SCNVector3(0, Float(h * 0.5 - topH * 0.5), 0)
            container.addChildNode(topNode)

            // 四支桌腳
            let legT = min(w, d) * 0.07
            let legH = h - topH
            let legGeo = SCNBox(width: legT, height: legH, length: legT, chamferRadius: 0.005)
            legGeo.materials = [darkMat]
            for sx in [-1.0, 1.0] {
                for sz in [-1.0, 1.0] {
                    let leg = SCNNode(geometry: legGeo)
                    leg.position = SCNVector3(
                        Float(sx) * Float(w * 0.5 - legT * 1.2),
                        Float(-h * 0.5 + legH * 0.5),
                        Float(sz) * Float(d * 0.5 - legT * 1.2)
                    )
                    container.addChildNode(leg)
                }
            }

        case .chair:
            let seatY = -h * 0.5 + h * 0.50
            let seatH: CGFloat = 0.05
            let seat = SCNBox(width: w, height: seatH, length: d, chamferRadius: 0.02)
            seat.materials = [primaryMat]
            let seatNode = SCNNode(geometry: seat)
            seatNode.position = SCNVector3(0, Float(seatY), 0)
            container.addChildNode(seatNode)

            let backH = h * 0.48
            let back = SCNBox(width: w, height: backH, length: 0.05, chamferRadius: 0.02)
            back.materials = [primaryMat]
            let backNode = SCNNode(geometry: back)
            backNode.position = SCNVector3(0, Float(seatY + backH * 0.5), Float(-d * 0.5 + 0.03))
            container.addChildNode(backNode)

            let legH = h * 0.50
            let legGeo = SCNBox(width: 0.04, height: legH, length: 0.04, chamferRadius: 0.005)
            legGeo.materials = [darkMat]
            for sx in [-1.0, 1.0] {
                for sz in [-1.0, 1.0] {
                    let leg = SCNNode(geometry: legGeo)
                    leg.position = SCNVector3(
                        Float(sx) * Float(w * 0.42),
                        Float(-h * 0.5 + legH * 0.5),
                        Float(sz) * Float(d * 0.42)
                    )
                    container.addChildNode(leg)
                }
            }

        case .plant:
            let potH = h * 0.35
            let potR = min(w, d) * 0.36
            let pot = SCNCylinder(radius: potR, height: potH)
            pot.materials = [makeMaterial(color: UIColor(red: 0.72, green: 0.50, blue: 0.38, alpha: 1.0), isSelected: isSelected)]
            let potNode = SCNNode(geometry: pot)
            potNode.position = SCNVector3(0, Float(-h * 0.5 + potH * 0.5), 0)
            container.addChildNode(potNode)

            let crown = SCNSphere(radius: min(w, d) * 0.48)
            crown.materials = [primaryMat]
            let crownNode = SCNNode(geometry: crown)
            crownNode.position = SCNVector3(0, Float(-h * 0.5 + potH + (h - potH) * 0.45), 0)
            container.addChildNode(crownNode)

        case .television:
            let screen = SCNBox(width: w, height: h, length: max(0.04, min(d, 0.08)), chamferRadius: 0.01)
            screen.materials = [darkMat]
            container.addChildNode(SCNNode(geometry: screen))

        default:
            let box = SCNBox(width: w, height: h, length: d, chamferRadius: 0.025)
            box.materials = [primaryMat]
            container.addChildNode(SCNNode(geometry: box))
        }

        // 選中時底部加一圈亮藍色光環框
        if isSelected {
            let ring = SCNBox(width: w + 0.08, height: 0.02, length: d + 0.08, chamferRadius: 0.01)
            let ringMat = SCNMaterial()
            ringMat.diffuse.contents = UIColor(red: 0.14, green: 0.45, blue: 0.88, alpha: 0.9)
            ringMat.emission.contents = UIColor(red: 0.14, green: 0.45, blue: 0.88, alpha: 0.45)
            ring.materials = [ringMat]
            let ringNode = SCNNode(geometry: ring)
            ringNode.position = SCNVector3(0, Float(-h * 0.5 + 0.01), 0)
            container.addChildNode(ringNode)
        }

        return container
    }

    private static func makeMaterial(color: UIColor, isSelected: Bool) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        mat.roughness.contents = 0.72
        if isSelected {
            mat.emission.contents = UIColor(red: 0.10, green: 0.35, blue: 0.78, alpha: 0.25)
        }
        return mat
    }
}
