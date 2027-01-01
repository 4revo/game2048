import SwiftUI
import UIKit

/// 棋盘上的一个方块。
///
/// `id` 在整个生命周期内保持不变，UI 依赖它来把「移动」渲染成位移动画。
struct Tile: Identifiable, Equatable {
    let id: Int
    var value: Int
    /// 在 4x4 棋盘中的位置：0 ..< 16。
    var index: Int

    var row: Int { index / GameBoard.size }
    var col: Int { index % GameBoard.size }
}

/// 需要以弹窗形式告知玩家的状态。
enum GameAlert: String, Identifiable, Equatable {
    case win
    case gameOver

    var id: String { rawValue }
}

/// 游戏主 ViewModel：负责把纯逻辑棋盘接到 SwiftUI 上，并维护用于动画的方块列表。
@MainActor
final class GameViewModel: ObservableObject {
    /// 当前所有方块（用于带动画的渲染）。
    @Published private(set) var tiles: [Tile] = []
    /// 当前分数。
    @Published private(set) var score = 0
    /// 胜利 / 失败弹窗。
    @Published var alert: GameAlert?

    private var board = GameBoard()
    private var nextTileID = 0
    /// 一局内只提示一次 2048。
    private var hasAnnouncedWin = false
    private let haptics = HapticsEngine()

    init() {
        startNewGame()
    }

    /// 弹窗出现时暂停输入，避免在 Alert 上层继续滑动。
    var isInputBlocked: Bool {
        alert != nil
    }

    // MARK: - 开局 / 重开

    /// 重新开始：清空棋盘并随机放两枚方块。
    func startNewGame() {
        board = GameBoard()
        tiles = []
        score = 0
        alert = nil
        hasAnnouncedWin = false
        nextTileID = 0
        haptics.prepare()
        spawnRandomTile()
        spawnRandomTile()
    }

    // MARK: - 移动

    func move(_ direction: MoveDirection) {
        guard !isInputBlocked else { return }

        let outcome = board.moved(direction)
        // 无效移动：不生成新方块、不加分、不触发动画。
        guard outcome.changed else { return }

        board = outcome.board
        if outcome.gained > 0 {
            score += outcome.gained
            haptics.merge()
        } else {
            haptics.move()
        }

        withAnimation(.easeInOut(duration: 0.12)) {
            tiles = tiles.advanced(direction: direction)
            spawnRandomTile()
        }

        evaluateState()
    }

    /// 胜利弹窗里点「继续游戏」后调用（Alert 会自动清空 `alert`，这里做个兜底）。
    func resumeAfterWin() {
        alert = nil
    }

    // MARK: - 私有

    /// 在随机空格生成一枚新方块（90% 为 2，10% 为 4）。
    private func spawnRandomTile() {
        guard let index = board.emptyIndices.randomElement() else { return }
        let value = GameBoard.randomSpawnValue()
        board.insert(value, at: index)
        tiles.append(Tile(id: nextTileID, value: value, index: index))
        nextTileID += 1
    }

    /// 每步之后检查胜利 / 失败。
    private func evaluateState() {
        if !hasAnnouncedWin, board.hasWon {
            hasAnnouncedWin = true
            haptics.win()
            alert = .win
            return
        }
        if board.isGameOver {
            haptics.gameOver()
            alert = .gameOver
        }
    }
}

// MARK: - 方块位置推演

extension Array where Element == Tile {
    /// 按 2048 规则推演出移动后每个方块的新位置。
    ///
    /// 合并出来的方块继承「更靠近目标边缘」那一块的 `id`，被合并掉的那块会从数组里消失，
    /// 于是 SwiftUI 能自动把「消失 + 数值翻倍」渲染成合并动画。
    func advanced(direction: MoveDirection) -> [Tile] {
        var tilesByIndex: [Int: Tile] = [:]
        for tile in self {
            tilesByIndex[tile.index] = tile
        }

        var result: [Tile] = []

        for line in 0..<GameBoard.size {
            let indices = GameBoard.lineIndices(direction, line: line)
            let lineTiles = indices.compactMap { tilesByIndex[$0] }

            var slot = 0
            var cursor = 0
            while cursor < lineTiles.count {
                if cursor + 1 < lineTiles.count, lineTiles[cursor].value == lineTiles[cursor + 1].value {
                    var merged = lineTiles[cursor]
                    merged.value *= 2
                    merged.index = indices[slot]
                    result.append(merged)
                    cursor += 2
                } else {
                    var tile = lineTiles[cursor]
                    tile.index = indices[slot]
                    result.append(tile)
                    cursor += 1
                }
                slot += 1
            }
        }

        return result
    }
}

// MARK: - 触觉反馈

/// 轻量封装 UIImpactFeedbackGenerator，避免频繁创建发生器。
@MainActor
final class HapticsEngine {
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)

    func prepare() {
        light.prepare()
        medium.prepare()
        heavy.prepare()
    }

    func move() {
        light.impactOccurred()
    }

    func merge() {
        medium.impactOccurred()
    }

    func win() {
        heavy.impactOccurred()
    }

    func gameOver() {
        heavy.impactOccurred()
    }
}
