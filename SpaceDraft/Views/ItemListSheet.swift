import SwiftUI

/// 空間物件總覽面板（列出目前顯示的所有物件，以及已移除但可隨時還原的掃描辨識物件）
struct ItemListSheet: View {
    @Environment(\.dismiss) private var dismiss

    let project: SpaceProject
    let onSelect: (UUID) -> Void
    let onRemove: (UUID) -> Void
    let onRestore: (UUID) -> Void

    var body: some View {
        NavigationStack {
            List {
                Section("目前顯示中 (\(project.activeItems.count))") {
                    if project.activeItems.isEmpty {
                        Text("目前空間中沒有擺放任何物件，可點擊下方「新增物件」自行配置。")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(project.activeItems) { item in
                            Button {
                                onSelect(item.id)
                            } label: {
                                itemRow(item, isRemoved: false)
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    onRemove(item.id)
                                } label: {
                                    Label("移除", systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                if !project.removedScannedItems.isEmpty {
                    Section("已移除的掃描辨識物件 (\(project.removedScannedItems.count))") {
                        ForEach(project.removedScannedItems) { item in
                            HStack {
                                itemRow(item, isRemoved: true)
                                Spacer()
                                Button("還原") {
                                    onRestore(item.id)
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                            }
                        }
                    }
                }
            }
            .navigationTitle("物件清單")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func itemRow(_ item: RoomItem, isRemoved: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: item.category.sfSymbolName)
                .font(.title3)
                .foregroundStyle(isRemoved ? .secondary : AppTheme.color(fromHex: item.colorHex))
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.displayName)
                        .font(.body.weight(.medium))
                        .foregroundStyle(isRemoved ? .secondary : .primary)
                    Text(item.origin.localizedLabel)
                        .font(.caption2)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.secondary.opacity(0.14), in: Capsule())
                        .foregroundStyle(.secondary)
                }

                let w = project.measurementUnit.formatLength(meters: Double(item.dimensions.x))
                let d = project.measurementUnit.formatLength(meters: Double(item.dimensions.z))
                let h = project.measurementUnit.formatLength(meters: Double(item.dimensions.y))
                Text("\(w) × \(d) × 高 \(h)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
