import SwiftUI
import UIKit

/// SpaceDraft 建築設計圖風格配色與工具
enum AppTheme {
    static let accent = Color(red: 0.14, green: 0.45, blue: 0.88)
    static let blueprintBgLight = Color(red: 0.97, green: 0.98, blue: 0.995)
    static let blueprintGridLight = Color(red: 0.86, green: 0.90, blue: 0.95)
    static let wallStroke = Color(red: 0.15, green: 0.19, blue: 0.25)
    static let windowStroke = Color(red: 0.18, green: 0.56, blue: 0.89)
    static let doorStroke = Color(red: 0.78, green: 0.44, blue: 0.16)
    static let dimensionText = Color(red: 0.25, green: 0.33, blue: 0.45)
    static let selectionHighlight = Color(red: 0.14, green: 0.45, blue: 0.88)

    static func color(fromHex hex: String) -> Color {
        Color(uiColor: uiColor(fromHex: hex))
    }

    static func uiColor(fromHex hex: String) -> UIColor {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if cleaned.hasPrefix("#") {
            cleaned.removeFirst()
        }
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else {
            return UIColor(red: 0.35, green: 0.50, blue: 0.65, alpha: 1.0)
        }
        let r = CGFloat((value & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((value & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(value & 0x0000FF) / 255.0
        return UIColor(red: r, green: g, blue: b, alpha: 1.0)
    }
}
