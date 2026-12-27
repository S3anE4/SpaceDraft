import SwiftUI

/// 首頁：空間專案清單與啟動即時 LiDAR 掃描入口
struct ProjectListView: View {
    @EnvironmentObject private var store: ProjectStore

    @State private var isShowingScanner = false
    @State private var navigationPath: [UUID] = []
    @State private var renamingProject: SpaceProject?
    @State private var renameDraft: String = ""

    var body: some View {
        NavigationStack(path: $navigationPath) {
            List {
                // 頂部快速掃描卡片
                Section {
                    scanHeroCard
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                // 空間專案列表
                Section {
                    ForEach(store.projects) { project in
                        NavigationLink(value: project.id) {
                            projectRow(project)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                store.delete(id: project.id)
                            } label: {
                                Label("刪除", systemImage: "trash")
                            }

                            Button {
                                store.duplicate(id: project.id)
                            } label: {
                                Label("複製", systemImage: "doc.on.doc")
                            }
                            .tint(.blue)
                        }
                        .contextMenu {
                            Button {
                                renamingProject = project
                                renameDraft = project.name
                            } label: {
                                Label("重新命名", systemImage: "pencil")
                            }

                            Button {
                                store.duplicate(id: project.id)
                            } label: {
                                Label("建立副本", systemImage: "doc.on.doc")
                            }

                            Button(role: .destructive) {
                                store.delete(id: project.id)
                            } label: {
                                Label("刪除專案", systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text("空間專案 (\(store.projects.count))")
                        Spacer()
                        Button("重置範例") {
                            store.resetDemoProject()
                        }
                        .font(.caption)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("SpaceDraft")
            .navigationDestination(for: UUID.self) { projectID in
                SpaceEditorView(projectID: projectID)
            }
            .fullScreenCover(isPresented: $isShowingScanner) {
                RoomScannerView { newProject in
                    store.save(newProject)
                    navigationPath.append(newProject.id)
                }
            }
            .alert("重新命名空間專案", isPresented: Binding(
                get: { renamingProject != nil },
                set: { if !$0 { renamingProject = nil } }
            )) {
                TextField("專案名稱", text: $renameDraft)
                Button("取消", role: .cancel) { renamingProject = nil }
                Button("儲存") {
                    if var proj = renamingProject {
                        let trimmed = renameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty {
                            proj.name = trimmed
                            store.save(proj)
                        }
                    }
                    renamingProject = nil
                }
            }
        }
    }

    private var scanHeroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Label(
                        RoomScanSessionManager.isLiDARSupported ? "LiDAR 空間量測就緒" : "範例瀏覽模式",
                        systemImage: RoomScanSessionManager.isLiDARSupported ? "arkit" : "cube.transparent"
                    )
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))

                    Text("即時掃描室內空間")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text("透過 iPhone LiDAR 掃描單房或整戶格局，自動產生精準 2D/3D 尺寸設計圖並辨識室內家具。")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
            }

            Button {
                isShowingScanner = true
            } label: {
                HStack {
                    Image(systemName: "camera.viewfinder")
                    Text("開始掃描空間")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(.white, in: RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(AppTheme.accent)
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    AppTheme.accent,
                    Color(red: 0.09, green: 0.27, blue: 0.62)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 18)
        )
        .padding(.vertical, 6)
    }

    private func projectRow(_ project: SpaceProject) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.accent.opacity(0.12))
                    .frame(width: 52, height: 52)
                Image(systemName: project.isDemo ? "building.2.crop.circle.fill" : "square.split.2x2.fill")
                    .font(.title3)
                    .foregroundStyle(AppTheme.accent)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(project.name)
                        .font(.headline)
                        .lineLimit(1)
                    if project.isDemo {
                        Text("範例")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.18), in: Capsule())
                            .foregroundStyle(.orange)
                    }
                }

                HStack(spacing: 10) {
                    Label(project.areaUnit.formatArea(squareMeters: project.totalAreaSquareMeters), systemImage: "ruler")
                    Label("\(project.activeItems.count) 物件", systemImage: "sofa")
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                Text("更新於 \(project.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}
