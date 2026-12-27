import SwiftUI
import SceneKit

/// 互動式 3D 空間模型視圖（流暢軌道相機控制 + 點擊選取物件 + 無閃爍即時同步物件增刪）
struct Scene3DView: UIViewRepresentable {
    let project: SpaceProject
    @Binding var selectedItemID: UUID?
    let wallStyle: Scene3DBuilder.WallStyle

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView(frame: .zero)
        scnView.allowsCameraControl = true
        scnView.autoenablesDefaultLighting = false
        scnView.antialiasingMode = .multisampling4X
        scnView.preferredFramesPerSecond = 120
        scnView.backgroundColor = UIColor(red: 0.94, green: 0.96, blue: 0.98, alpha: 1.0)

        let scene = Scene3DBuilder.buildScene(
            project: project,
            selectedItemID: selectedItemID,
            wallStyle: wallStyle,
            includeCameraAndLights: true
        )
        scnView.scene = scene

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        scnView.addGestureRecognizer(tap)

        context.coordinator.lastRenderSignature = renderSignature()
        return scnView
    }

    func updateUIView(_ scnView: SCNView, context: Context) {
        context.coordinator.parent = self
        let signature = renderSignature()
        guard signature != context.coordinator.lastRenderSignature,
              let scene = scnView.scene else {
            return
        }
        context.coordinator.lastRenderSignature = signature

        // 只替換內容根節點，完整保留使用者目前的 3D 旋轉縮放視角
        scene.rootNode.childNode(withName: Scene3DBuilder.contentRootNodeName, recursively: false)?
            .removeFromParentNode()
        let updatedRoot = Scene3DBuilder.buildContentNode(
            project: project,
            selectedItemID: selectedItemID,
            wallStyle: wallStyle
        )
        scene.rootNode.addChildNode(updatedRoot)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    private func renderSignature() -> Int {
        var hasher = Hasher()
        hasher.combine(project.surfaces)
        hasher.combine(project.items)
        hasher.combine(selectedItemID)
        hasher.combine(wallStyle)
        return hasher.finalize()
    }

    final class Coordinator: NSObject {
        var parent: Scene3DView
        var lastRenderSignature: Int = 0

        init(_ parent: Scene3DView) {
            self.parent = parent
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let scnView = gesture.view as? SCNView else { return }
            let location = gesture.location(in: scnView)
            let hits = scnView.hitTest(location, options: [.searchMode: SCNHitTestSearchMode.all.rawValue])

            for hit in hits {
                if let itemID = Scene3DBuilder.itemID(from: hit.node) {
                    DispatchQueue.main.async {
                        self.parent.selectedItemID = itemID
                    }
                    return
                }
            }

            DispatchQueue.main.async {
                self.parent.selectedItemID = nil
            }
        }
    }
}
