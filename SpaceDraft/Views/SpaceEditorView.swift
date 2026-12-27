import SwiftUI

/// 核心 2D / 3D 設計圖編輯工作區（共用單一 SpaceProject 資料源，支援物件即時增刪改與復原）
struct SpaceEditorView: View {
    enum DisplayMode: String, CaseIterable, Identifiable {
        case plan2D = "2D 設計圖"
        case model3D = "3D 模型"

        var id: String { rawValue }
    }

    @EnvironmentObject private var store: ProjectStore
    let projectID: UUID

    @State private var project: SpaceProject = DemoProjectFactory.makeSampleApartment()
    @State private var didLoadProject = false
    @State private var displayMode: DisplayMode = .plan2D
    @State private var selectedItemID: UUID?

    // 視覺顯示偏好
    @State private var showDimensions = true
    @State private var showGrid = true
    @State private var wallStyle: Scene3DBuilder.WallStyle = .cutaway

    // 簡易復原堆疊
    @State private var undoStack: [SpaceProject] = []

    // 彈出面板控制
    @State private var isShowingCatalog = false
    @State private var isShowingItemList = false
    @State private var isShowingInspector = false
    @State private var isShowingExport = false

    private var selectedItem: RoomItem? {
        guard let id = selectedItemID else { return nil }
        return project.activeItems.first { $0.id == id }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // 主繪圖區（2D / 3D 無縫切換）
            Group {
                switch displayMode {
                case .plan2D:
                    FloorPlan2DView(
                        project: $project,
                        selectedItemID: $selectedItemID,
                        showDimensions: showDimensions,
                        showGrid: showGrid,
                        onCommitEdit: {
                            store.save(project)
                        }
                    )
                case .model3D:
                    Scene3DView(
                        project: project,
                        selectedItemID: $selectedItemID,
                        wallStyle: wallStyle
                    )
                    .ignoresSafeArea(edges: .bottom)
                }
            }

            // 底部控制區（選中物件快捷條 + 主工具列）
            VStack(spacing: 10) {
                if let item = selectedItem {
                    selectedItemToolbar(item)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                mainBottomToolbar
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("檢視模式", selection: $displayMode) {
                    ForEach(DisplayMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 190)
            }

            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    performUndo()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .disabled(undoStack.isEmpty)
                .accessibilityLabel("復原")

                Menu {
                    if displayMode == .plan2D {
                        Toggle("顯示牆面尺寸", isOn: $showDimensions)
                        Toggle("顯示比例方格", isOn: $showGrid)
                    } else {
                        Picker("3D 牆面高度", selection: $wallStyle) {
                            ForEach(Scene3DBuilder.WallStyle.allCases) { style in
                                Text(style.rawValue).tag(style)
                            }
                        }
                    }

                    Divider()

                    Menu("長度單位：\(project.measurementUnit.shortLabel)") {
                        ForEach(MeasurementUnit.allCases) { unit in
                            Button {
                                applyMutation { $0.measurementUnit = unit }
                            } label: {
                                if project.measurementUnit == unit {
                                    Label(unit.displayName, systemImage: "checkmark")
                                } else {
                                    Text(unit.displayName)
                                }
                            }
                        }
                    }

                    Menu("面積單位：\(project.areaUnit.displayName)") {
                        ForEach(AreaUnit.allCases) { unit in
                            Button {
                                applyMutation { $0.areaUnit = unit }
                            } label: {
                                if project.areaUnit == unit {
                                    Label(unit.displayName, systemImage: "checkmark")
                                } else {
                                    Text(unit.displayName)
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
            }
        }
        .onAppear {
            if !didLoadProject, let loaded = store.project(for: projectID) {
                project = loaded
                didLoadProject = true
            }
        }
        .sheet(isPresented: $isShowingCatalog) {
            ItemCatalogSheet { category, customName, dims in
                applyMutation { proj in
                    let added = proj.addCustomItem(
                        category: category,
                        customName: customName,
                        dimensions: dims
                    )
                    selectedItemID = added.id
                }
            }
        }
        .sheet(isPresented: $isShowingItemList) {
            ItemListSheet(
                project: project,
                onSelect: { id in
                    selectedItemID = id
                    isShowingItemList = false
                },
                onRemove: { id in
                    applyMutation { proj in
                        proj.removeItem(id: id)
                        if selectedItemID == id {
                            selectedItemID = nil
                        }
                    }
                },
                onRestore: { id in
                    applyMutation { proj in
                        proj.restoreItem(id: id)
                        selectedItemID = id
                    }
                }
            )
        }
        .sheet(isPresented: $isShowingInspector) {
            if let item = selectedItem {
                ItemInspectorSheet(
                    item: item,
                    unit: project.measurementUnit,
                    onSave: { updated in
                        applyMutation { $0.updateItem(updated) }
                    },
                    onRemove: {
                        let targetID = item.id
                        applyMutation { $0.removeItem(id: targetID) }
                        selectedItemID = nil
                        isShowingInspector = false
                    }
                )
            }
        }
        .sheet(isPresented: $isShowingExport) {
            ExportSheet(project: project, wallStyle: wallStyle)
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.85), value: selectedItemID)
    }

    // MARK: - Subviews

    private func selectedItemToolbar(_ item: RoomItem) -> some View {
        HStack(spacing: 10) {
            Image(systemName: item.category.sfSymbolName)
                .foregroundStyle(AppTheme.color(fromHex: item.colorHex))
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.displayName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                let w = project.measurementUnit.formatLength(meters: Double(item.dimensions.x))
                let d = project.measurementUnit.formatLength(meters: Double(item.dimensions.z))
                let h = project.measurementUnit.formatLength(meters: Double(item.dimensions.y))
                Text("\(w) × \(d) × 高 \(h)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // 快速旋轉 45°
            Button {
                applyMutation { proj in
                    if var target = proj.items.first(where: { $0.id == item.id }) {
                        target.yaw = GeometryMath.normalizeRadians(target.yaw + .pi / 4)
                        proj.updateItem(target)
                    }
                }
            } label: {
                Image(systemName: "rotate.right")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 34, height: 34)
                    .background(Color.secondary.opacity(0.14), in: Circle())
            }
            .accessibilityLabel("旋轉 45 度")

            // 屬性精調
            Button {
                isShowingInspector = true
            } label: {
                Image(systemName: "slider.horizontal.2.square")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 34, height: 34)
                    .background(AppTheme.accent.opacity(0.14), in: Circle())
                    .foregroundStyle(AppTheme.accent)
            }
            .accessibilityLabel("調整物件尺寸與屬性")

            // 移除物件
            Button(role: .destructive) {
                applyMutation { $0.removeItem(id: item.id) }
                selectedItemID = nil
            } label: {
                Image(systemName: "trash.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 34, height: 34)
                    .background(Color.red.opacity(0.14), in: Circle())
                    .foregroundStyle(.red)
            }
            .accessibilityLabel("移除物件")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.10), radius: 8, y: 3)
    }

    private var mainBottomToolbar: some View {
        HStack(spacing: 0) {
            toolbarButton(
                title: "新增物件",
                icon: "plus.circle.fill",
                tint: AppTheme.accent
            ) {
                isShowingCatalog = true
            }

            Divider().frame(height: 26)

            toolbarButton(
                title: "物件清單 (\(project.activeItems.count))",
                icon: "list.bullet.rectangle",
                tint: .primary
            ) {
                isShowingItemList = true
            }

            Divider().frame(height: 26)

            toolbarButton(
                title: "匯出設計圖",
                icon: "square.and.arrow.up",
                tint: .primary
            ) {
                isShowingExport = true
            }
        }
        .padding(.vertical, 8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
    }

    private func toolbarButton(
        title: String,
        icon: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                Text(title)
                    .font(.caption2.weight(.medium))
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
    }

    // MARK: - State Mutation & Undo

    private func applyMutation(_ block: (inout SpaceProject) -> Void) {
        undoStack.append(project)
        if undoStack.count > 25 {
            undoStack.removeFirst()
        }
        block(&project)
        store.save(project)
    }

    private func performUndo() {
        guard let previous = undoStack.popLast() else { return }
        project = previous
        if let selected = selectedItemID, !project.activeItems.contains(where: { $0.id == selected }) {
            selectedItemID = nil
        }
        store.save(project)
    }
}
