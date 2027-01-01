import SwiftUI

/// 4x4 棋盘：底层是圆角底板 + 16 个空格位，上层是带位移动画的方块。
struct BoardView: View {
    let tiles: [Tile]
    /// 棋盘整体边长（由 GameView 根据屏幕尺寸计算后传入）。
    let side: CGFloat

    /// 格间距按棋盘尺寸等比缩放。
    private var spacing: CGFloat {
        max(6, side * 0.028)
    }

    /// 单格边长。
    private var tileSide: CGFloat {
        (side - spacing * CGFloat(GameBoard.size + 1)) / CGFloat(GameBoard.size)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: max(8, side * 0.03), style: .continuous)
                .fill(AppTheme.board)
                .frame(width: side, height: side)

            // 空格子
            ForEach(0..<GameBoard.cellCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: tileCornerRadius, style: .continuous)
                    .fill(AppTheme.emptyCell)
                    .frame(width: tileSide, height: tileSide)
                    .offset(x: offsetX(for: index), y: offsetY(for: index))
            }

            // 方块
            ForEach(tiles) { tile in
                TileView(value: tile.value, side: tileSide)
                    .frame(width: tileSide, height: tileSide)
                    .offset(x: offsetX(for: tile.index), y: offsetY(for: tile.index))
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: max(8, side * 0.03), style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("2048 棋盘")
    }

    private var tileCornerRadius: CGFloat {
        max(4, side * 0.025)
    }

    private func offsetX(for index: Int) -> CGFloat {
        let col = index % GameBoard.size
        return spacing + CGFloat(col) * (tileSide + spacing)
    }

    private func offsetY(for index: Int) -> CGFloat {
        let row = index / GameBoard.size
        return spacing + CGFloat(row) * (tileSide + spacing)
    }
}

#Preview("棋盘") {
    ZStack {
        AppTheme.background.ignoresSafeArea()
        BoardView(
            tiles: [
                Tile(id: 0, value: 2, index: 0),
                Tile(id: 1, value: 4, index: 1),
                Tile(id: 2, value: 8, index: 2),
                Tile(id: 3, value: 16, index: 3),
                Tile(id: 4, value: 128, index: 4),
                Tile(id: 5, value: 1024, index: 5),
                Tile(id: 6, value: 2048, index: 10)
            ],
            side: 340
        )
    }
}
