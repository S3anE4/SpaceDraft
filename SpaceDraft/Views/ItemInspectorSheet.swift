import SwiftUI

/// 物件屬性精調面板（修改名稱、長寬高尺寸、旋轉角度、位置微調、外觀顏色、移除）
struct ItemInspectorSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var draft: RoomItem
    let unit: MeasurementUnit
    let onSave: (RoomItem) -> Void
    let onRemove: () -> Void

    private let paletteHexes: [String] = [
        "#5B7FA6", "#B08968", "#4D9078", "#7F8FA6",
        "#A44A3F", "#7C6F9F", "#495057", "#CBD5E1"
    ]

    init(
        item: RoomItem,
        unit: MeasurementUnit,
        onSave: @escaping (RoomItem) -> Void,
        onRemove: @escaping () -> Void
    ) {
        self._draft = State(initialValue: item)
        self.unit = unit
        self.onSave = onSave
        self.onRemove = onRemove
    }

    private var rotationDegreesBinding: Binding<Double> {
        Binding(
            get: { Double(GeometryMath.degrees(from: draft.yaw)) },
            set: { draft.yaw = GeometryMath.radians(from: Float($0)) }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("基本資訊") {
                    TextField("自訂名稱", text: Binding(
                        get: { draft.customName ?? draft.category.localizedName },
                        set: { draft.customName = $0 }
                    ))

                    HStack {
                        Text("類型")
                        Spacer()
                        Label(draft.category.localizedName, systemImage: draft.category.sfSymbolName)
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("來源")
                        Spacer()
                        Text(draft.origin.localizedLabel)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("尺寸調整（公分）") {
                    sliderRow(
                        title: "寬度 (X)",
                        meters: Binding(
                            get: { Double(draft.dimensions.x) },
                            set: { draft.dimensions.x = Float($0) }
                        ),
                        range: 0.15...5.0
                    )

                    sliderRow(
                        title: "深度 (Z)",
                        meters: Binding(
                            get: { Double(draft.dimensions.z) },
                            set: { draft.dimensions.z = Float($0) }
                        ),
                        range: 0.10...4.0
                    )

                    sliderRow(
                        title: "高度 (Y)",
                        meters: Binding(
                            get: { Double(draft.dimensions.y) },
                            set: { draft.dimensions.y = Float($0) }
                        ),
                        range: 0.10...3.2
                    )
                }

                Section("方位與位置微調") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("水平旋轉角度")
                            Spacer()
                            Text("\(Int(rotationDegreesBinding.wrappedValue.rounded()))°")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: rotationDegreesBinding, in: -180...180, step: 5)
                    }

                    HStack(spacing: 8) {
                        ForEach([-90, -15, 15, 90], id: \.self) { delta in
                            Button("\(delta > 0 ? "+" : "")\(delta)°") {
                                let rad = GeometryMath.radians(from: Float(delta))
                                draft.yaw = GeometryMath.normalizeRadians(draft.yaw + rad)
                            }
                            .buttonStyle(.bordered)
                            .frame(maxWidth: .infinity)
                        }
                    }

                    // 十字微調方向鍵（每次 10 cm）
                    VStack(spacing: 8) {
                        Text("平面位置微調（每步 10 cm）")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        HStack(spacing: 12) {
                            nudgeButton("左", icon: "arrow.left") { draft.position.x -= 0.10 }
                            nudgeButton("上", icon: "arrow.up") { draft.position.z -= 0.10 }
                            nudgeButton("下", icon: "arrow.down") { draft.position.z += 0.10 }
                            nudgeButton("右", icon: "arrow.right") { draft.position.x += 0.10 }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("外觀色票") {
                    HStack(spacing: 12) {
                        ForEach(paletteHexes, id: \.self) { hex in
                            Circle()
                                .fill(AppTheme.color(fromHex: hex))
                                .frame(width: 28, height: 28)
                                .overlay {
                                    if draft.colorHex.uppercased() == hex.uppercased() {
                                        Circle()
                                            .strokeBorder(.primary, lineWidth: 2.5)
                                            .padding(-3)
                                    }
                                }
                                .onTapGesture {
                                    draft.colorHex = hex
                                }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Button(role: .destructive) {
                        onRemove()
                    } label: {
                        Label(
                            draft.origin == .scanned ? "從設計圖移除（可於清單還原）" : "刪除此物件",
                            systemImage: "trash"
                        )
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle("物件屬性")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("套用") {
                        onSave(draft)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func sliderRow(
        title: String,
        meters: Binding<Double>,
        range: ClosedRange<Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(unit.formatLength(meters: meters.wrappedValue))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: meters, in: range, step: 0.02)
        }
    }

    private func nudgeButton(_ label: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                Text(label).font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
        .buttonStyle(.bordered)
    }
}
