import Foundation

/// 滑动方向。
enum MoveDirection: CaseIterable {
    case up
    case down
    case left
    case right
}

/// 2048 棋盘的纯逻辑实现。
///
/// 完全不依赖 SwiftUI / UIKit，可以脱离 UI 单独做单元测试。
/// 棋盘用长度 16 的一维数组存储，索引 = row * size + col，`0` 表示空格。
struct GameBoard: Equatable {
    static let size = 4
    static let cellCount = size * size
    static let winningValue = 2048

    /// 16 个格子（只读，外部通过 `moved` / `insert` 修改）。
    private(set) var cells: [Int]
    /// 当前累计得分。
    private(set) var score: Int

    init(cells: [Int] = Array(repeating: 0, count: GameBoard.cellCount), score: Int = 0) {
        precondition(cells.count == GameBoard.cellCount, "棋盘必须是 4x4（16 个格子）")
        self.cells = cells
        self.score = score
    }

    // MARK: - 基础查询

    static func index(row: Int, col: Int) -> Int {
        row * size + col
    }

    func value(row: Int, col: Int) -> Int {
        cells[GameBoard.index(row: row, col: col)]
    }

    /// 所有空格的下标。
    var emptyIndices: [Int] {
        cells.indices.filter { cells[$0] == 0 }
    }

    var isFull: Bool {
        !cells.contains(0)
    }

    var maxValue: Int {
        cells.max() ?? 0
    }

    /// 是否已经出现过 2048（用于弹胜利提示）。
    var hasWon: Bool {
        cells.contains { $0 >= GameBoard.winningValue }
    }

    /// 是否还能继续操作：有空格，或存在上下 / 左右相邻的相同数字。
    var canMove: Bool {
        if cells.contains(0) { return true }
        for row in 0..<GameBoard.size {
            for col in 0..<GameBoard.size {
                let current = value(row: row, col: col)
                if col + 1 < GameBoard.size, current == value(row: row, col: col + 1) { return true }
                if row + 1 < GameBoard.size, current == value(row: row + 1, col: col) { return true }
            }
        }
        return false
    }

    /// 棋盘填满且没有任何可合并项 => Game Over。
    var isGameOver: Bool {
        !canMove
    }

    // MARK: - 核心合并算法（纯函数）

    /// 把一条线（4 个格子，按“靠近目标边缘”的顺序排列）向左压缩并合并。
    ///
    /// 规则：
    /// 1. 先去掉 0 做压缩；
    /// 2. 相邻且相等的两块合并成一块，**同一块在一次移动里最多参与一次合并**；
    /// 3. 合并出来的新块不会与后面的块继续合并。
    ///
    /// 例：`[2, 2, 4, 0]` -> `[4, 4, 0, 0]`（不是 `[8, 0, 0, 0]`）
    ///
    /// - Returns: 合并后的新线（长度与入参一致）与本次获得的分数。
    static func collapse(_ line: [Int]) -> (line: [Int], gained: Int) {
        let tiles = line.filter { $0 != 0 }
        var result: [Int] = []
        var gained = 0
        var cursor = 0

        while cursor < tiles.count {
            if cursor + 1 < tiles.count, tiles[cursor] == tiles[cursor + 1] {
                let merged = tiles[cursor] * 2
                result.append(merged)
                gained += merged
                cursor += 2
            } else {
                result.append(tiles[cursor])
                cursor += 1
            }
        }

        while result.count < line.count {
            result.append(0)
        }
        return (result, gained)
    }

    /// 返回某一行 / 某一列的 16 格下标，顺序为“方块移动的目标方向在前”。
    ///
    /// 例如 `.left` 时第 0 行的返回值为 `[0, 1, 2, 3]`，`.right` 时为 `[3, 2, 1, 0]`。
    static func lineIndices(_ direction: MoveDirection, line: Int) -> [Int] {
        switch direction {
        case .left:
            return (0..<size).map { index(row: line, col: $0) }
        case .right:
            return (0..<size).reversed().map { index(row: line, col: $0) }
        case .up:
            return (0..<size).map { index(row: $0, col: line) }
        case .down:
            return (0..<size).reversed().map { index(row: $0, col: line) }
        }
    }

    /// 沿指定方向移动一次。
    ///
    /// - Returns: 新棋盘、本次得分、棋盘是否真的发生了变化（无效移动时 `changed == false`）。
    func moved(_ direction: MoveDirection) -> (board: GameBoard, gained: Int, changed: Bool) {
        var newCells = cells
        var gained = 0

        for line in 0..<GameBoard.size {
            let indices = GameBoard.lineIndices(direction, line: line)
            let values = indices.map { cells[$0] }
            let collapsed = GameBoard.collapse(values)
            gained += collapsed.gained
            for (slot, cellIndex) in indices.enumerated() {
                newCells[cellIndex] = collapsed.line[slot]
            }
        }

        let board = GameBoard(cells: newCells, score: score + gained)
        return (board, gained, newCells != cells)
    }

    // MARK: - 新方块

    /// 在指定空格写入一个方块（越界 / 非空格则忽略）。
    mutating func insert(_ value: Int, at index: Int) {
        guard cells.indices.contains(index), cells[index] == 0 else { return }
        cells[index] = value
    }

    /// 新方块的数值：90% 为 2，10% 为 4。
    static func randomSpawnValue<G: RandomNumberGenerator>(using generator: inout G) -> Int {
        Int.random(in: 0..<10, using: &generator) == 0 ? 4 : 2
    }

    static func randomSpawnValue() -> Int {
        var generator = SystemRandomNumberGenerator()
        return randomSpawnValue(using: &generator)
    }

    // MARK: - 调试

    /// 便于测试与日志输出的多行字符串。
    var debugDescriptionText: String {
        (0..<GameBoard.size).map { row in
            (0..<GameBoard.size)
                .map { String(value(row: row, col: $0)) }
                .joined(separator: "\t")
        }
        .joined(separator: "\n")
    }
}
