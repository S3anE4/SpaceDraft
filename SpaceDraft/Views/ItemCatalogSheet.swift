import SwiftUI

/// 新增物件目錄（支援分類瀏覽、搜尋、與自訂長寬高放置）
struct ItemCatalogSheet: View {
    @Environment(\.dismiss) private var dismiss

    let onAdd: (RoomItem.Category, String?, GeometryMath.Vector3) -> Void

    @State private var searchText = ""
    @State private var customName = ""
    @State private var customWidthCM: Double = 120
    @State private var customDepthCM: Double = 60
    @State private var customHeightCM: Double = 80

    private var filteredCategories: [RoomItem.Category] {
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return RoomItem.Category.allCases
        }
        return RoomItem.Category.allCases.filter {
            $0.localizedName.localizedCaseInsensitiveContains(searchText) ||
            $0.rawValue.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                // 快速自訂尺寸方塊區塊
                Section("自訂尺寸物件") {
                    TextField("物件名稱（例如：系統鞋櫃、神明桌）", text: $customName)

                    dimensionStepperRow(title: "寬度", valueCM: $customWidthCM, range: 20...500)
                    dimensionStepperRow(title: "深度", valueCM: $customDepthCM, range: 15...400)
                    dimensionStepperRow(title: "高度", valueCM: $customHeightCM, range: 15...300)

                    Button {
                        let dims = GeometryMath.Vector3(
                            x: Float(customWidthCM / 100.0),
                            y: Float(customHeightCM / 100.0),
                            z: Float(customDepthCM / 100.0)
                        )
                        let trimmed = customName.trimmingCharacters(in: .whitespacesAndNewlines)
                        onAdd(.customBox, trimmed.isEmpty ? "自訂物件" : trimmed, dims)
                        dismiss()
                    } label: {
                        Label("放置自訂物件至空間中央", systemImage: "plus.square.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }

                // 預設家具與家電目錄
                ForEach(RoomItem.CategoryGroup.allCases) { group in
                    let itemsInGroup = filteredCategories.filter { $0.group == group && $0 != .customBox }
                    if !itemsInGroup.isEmpty {
                        Section(group.rawValue) {
                            ForEach(itemsInGroup) { category in
                                Button {
                                    onAdd(category, nil, category.defaultDimensions)
                                    dismiss()
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: category.sfSymbolName)
                                            .font(.title3)
                                            .foregroundStyle(AppTheme.color(fromHex: category.defaultHexColor))
                                            .frame(width: 34)

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(category.localizedName)
                                                .font(.body.weight(.medium))
                                                .foregroundStyle(.primary)
                                            let d = category.defaultDimensions
                                            Text(String(
                                                format: "預設 %.0f × %.0f × 高 %.0f cm",
                                                d.x * 100, d.z * 100, d.y * 100
                                            ))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        }

                                        Spacer()

                                        Image(systemName: "plus.circle")
                                            .foregroundStyle(AppTheme.accent)
                                    }
                                    .padding(.vertical, 2)
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "搜尋沙發、書桌、冷氣、衣櫃...")
            .navigationTitle("新增空間物件")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }

    private func dimensionStepperRow(title: String, valueCM: Binding<Double>, range: ClosedRange<Double>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text("\(Int(valueCM.wrappedValue)) cm")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 68, alignment: .trailing)
            Stepper("", value: valueCM, in: range, step: 10)
                .labelsHidden()
        }
    }
}
