import SwiftUI

/// 经典 2048 配色表。
enum AppTheme {
    /// 页面背景 #FAF8EF
    static let background = Color(hex: 0xFAF8EF)
    /// 棋盘底色 #BBADA0
    static let board = Color(hex: 0xBBADA0)
    /// 空格子 #CDC1B4
    static let emptyCell = Color(hex: 0xCDC1B4)
    /// 标题 / 深色文字 #776E65
    static let titleText = Color(hex: 0x776E65)
    /// 浅色方块上的文字 #776E65
    static let darkText = Color(hex: 0x776E65)
    /// 深色方块上的文字 #F9F6F2
    static let lightText = Color(hex: 0xF9F6F2)

    /// 2 ~ 2048 的经典方块底色。
    static func tileColor(for value: Int) -> Color {
        switch value {
        case 2: return Color(hex: 0xEEE4DA)
        case 4: return Color(hex: 0xEDE0C8)
        case 8: return Color(hex: 0xF2B179)
        case 16: return Color(hex: 0xF59563)
        case 32: return Color(hex: 0xF67C5F)
        case 64: return Color(hex: 0xF65E3B)
        case 128: return Color(hex: 0xEDCF72)
        case 256: return Color(hex: 0xEDCC61)
        case 512: return Color(hex: 0xEDC850)
        case 1024: return Color(hex: 0xEDC53F)
        case 2048: return Color(hex: 0xEDC22E)
        default: return Color(hex: 0x3C3A32)
        }
    }

    /// 方块文字颜色：2 / 4 用深色，其余用浅色。
    static func textColor(for value: Int) -> Color {
        value <= 4 ? darkText : lightText
    }
}

extension Color {
    /// 用 0xRRGGBB 形式的十六进制创建颜色。
    init(hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}

/// 单个方块：圆角 + 自适应字号 + 合并时的弹性放大。
struct TileView: View {
    let value: Int
    /// 方块边长，用于按比例计算字号，保证 4 位数不溢出。
    let side: CGFloat

    @State private var popScale: CGFloat = 1

    private var fontSize: CGFloat {
        switch value {
        case 0..<100: return side * 0.42
        case 100..<1000: return side * 0.36
        case 1000..<10000: return side * 0.30
        default: return side * 0.24
        }
    }

    private var cornerRadius: CGFloat {
        max(4, side * 0.09)
    }

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(AppTheme.tileColor(for: value))
            .overlay {
                Text("\(value)")
                    .font(.system(size: fontSize, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.textColor(for: value))
                    .lineLimit(1)
                    .minimumScaleFactor(0.2)
                    .padding(.horizontal, 4)
            }
            .scaleEffect(popScale)
            .onChange(of: value) { oldValue, newValue in
                // 只有数值变大（合并）时才做弹一下的效果。
                guard newValue > oldValue else { return }
                withAnimation(.easeOut(duration: 0.08)) {
                    popScale = 1.14
                }
                withAnimation(.easeIn(duration: 0.13).delay(0.08)) {
                    popScale = 1
                }
            }
            .accessibilityLabel("方块 \(value)")
    }
}
