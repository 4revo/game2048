import XCTest
@testable import Game2048

/// 覆盖 2048 的核心合并规则与四方向一致性。
final class GameBoardTests: XCTestCase {

    // MARK: - 工具

    private func makeBoard(_ rows: [[Int]]) -> GameBoard {
        GameBoard(cells: rows.flatMap { $0 })
    }

    private func rows(of board: GameBoard) -> [[Int]] {
        stride(from: 0, to: GameBoard.cellCount, by: GameBoard.size).map { start in
            Array(board.cells[start..<(start + GameBoard.size)])
        }
    }

    // MARK: - 合并算法（纯函数 collapse）

    func testCollapseSingleMergeOnly() {
        // [2,2,4,0] 向左必须得到 [4,4,0,0]，不能连锁合成 8
        let result = GameBoard.collapse([2, 2, 4, 0])
        XCTAssertEqual(result.line, [4, 4, 0, 0])
        XCTAssertEqual(result.gained, 4)
    }

    func testCollapseChainDoesNotDoubleMerge() {
        // [4,4,8,0] 只能合并一次 -> [8,8,0,0]，不能变成 [16,0,0,0]
        let result = GameBoard.collapse([4, 4, 8, 0])
        XCTAssertEqual(result.line, [8, 8, 0, 0])
        XCTAssertEqual(result.gained, 8)
    }

    func testCollapseFourEqualTiles() {
        // [2,2,2,2] -> [4,4,0,0]，得 8 分（不是合成一个 8）
        let result = GameBoard.collapse([2, 2, 2, 2])
        XCTAssertEqual(result.line, [4, 4, 0, 0])
        XCTAssertEqual(result.gained, 8)
    }

    func testCollapseCompressesGapsFirst() {
        // 中间有空位时先压缩再合并
        let result = GameBoard.collapse([2, 0, 2, 4])
        XCTAssertEqual(result.line, [4, 4, 0, 0])
        XCTAssertEqual(result.gained, 4)

        let leadingGaps = GameBoard.collapse([0, 2, 0, 2])
        XCTAssertEqual(leadingGaps.line, [4, 0, 0, 0])
        XCTAssertEqual(leadingGaps.gained, 4)

        let noMerge = GameBoard.collapse([2, 0, 4, 0])
        XCTAssertEqual(noMerge.line, [2, 4, 0, 0])
        XCTAssertEqual(noMerge.gained, 0)

        let emptyLine = GameBoard.collapse([0, 0, 0, 0])
        XCTAssertEqual(emptyLine.line, [0, 0, 0, 0])
        XCTAssertEqual(emptyLine.gained, 0)
    }

    func testCollapseTripleEqualTiles() {
        // [2,2,2,0] -> [4,2,0,0]：最左边的两块先合并
        let result = GameBoard.collapse([2, 2, 2, 0])
        XCTAssertEqual(result.line, [4, 2, 0, 0])
        XCTAssertEqual(result.gained, 4)
    }

    // MARK: - 四方向一致性

    /// 四方向共用同一组预期：
    /// ```
    /// 2 2 4 4
    /// 0 0 0 0
    /// 2 0 2 0
    /// 4 4 4 4
    /// ```
    private func directionalBoard() -> GameBoard {
        makeBoard([
            [2, 2, 4, 4],
            [0, 0, 0, 0],
            [2, 0, 2, 0],
            [4, 4, 4, 4]
        ])
    }

    func testMoveLeft() {
        let outcome = directionalBoard().moved(.left)
        XCTAssertTrue(outcome.changed)
        XCTAssertEqual(rows(of: outcome.board), [
            [4, 8, 0, 0],
            [0, 0, 0, 0],
            [4, 0, 0, 0],
            [8, 8, 0, 0]
        ])
        XCTAssertEqual(outcome.gained, 32)
    }

    func testMoveRight() {
        let outcome = directionalBoard().moved(.right)
        XCTAssertTrue(outcome.changed)
        XCTAssertEqual(rows(of: outcome.board), [
            [0, 0, 4, 8],
            [0, 0, 0, 0],
            [0, 0, 0, 4],
            [0, 0, 8, 8]
        ])
        XCTAssertEqual(outcome.gained, 32)
    }

    func testMoveUp() {
        let outcome = directionalBoard().moved(.up)
        XCTAssertTrue(outcome.changed)
        XCTAssertEqual(rows(of: outcome.board), [
            [4, 2, 4, 8],
            [4, 4, 2, 0],
            [0, 0, 4, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertEqual(outcome.gained, 12)
    }

    func testMoveDown() {
        let outcome = directionalBoard().moved(.down)
        XCTAssertTrue(outcome.changed)
        XCTAssertEqual(rows(of: outcome.board), [
            [0, 0, 0, 0],
            [0, 0, 4, 0],
            [4, 2, 2, 0],
            [4, 4, 4, 8]
        ])
        XCTAssertEqual(outcome.gained, 12)
    }

    func testFourDirectionsKeepTileSum() {
        let board = directionalBoard()
        let originalSum = board.cells.reduce(0, +)
        for direction in MoveDirection.allCases {
            let outcome = board.moved(direction).board
            XCTAssertEqual(outcome.cells.reduce(0, +), originalSum,
                           "\(direction) 移动后所有方块数值之和必须守恒")
        }
    }

    // MARK: - 无效移动

    func testInvalidMoveKeepsBoardAndScore() {
        // 最左列已经贴边且左右都没有可合并项 -> 向左是无效移动
        let board = makeBoard([
            [2, 4, 8, 16],
            [4, 8, 16, 32],
            [8, 16, 32, 64],
            [16, 32, 64, 128]
        ])
        let outcome = board.moved(.left)
        XCTAssertFalse(outcome.changed)
        XCTAssertEqual(outcome.gained, 0)
        XCTAssertEqual(outcome.board.cells, board.cells)
        XCTAssertEqual(outcome.board.score, 0)
    }

    // MARK: - 计分

    func testScoreAccumulatesAcrossMoves() {
        var board = makeBoard([
            [2, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        let first = board.moved(.left)
        XCTAssertEqual(first.gained, 4)
        XCTAssertEqual(first.board.score, 4)
        board = first.board

        // 再放两块 4 并合并 -> 累计 4 + 8 = 12
        var cells = board.cells
        cells[1] = 4
        cells[2] = 4
        board = GameBoard(cells: cells, score: board.score)
        let second = board.moved(.left)
        XCTAssertEqual(second.gained, 8)
        XCTAssertEqual(second.board.score, 12)
    }

    // MARK: - 空格 / 新方块

    func testEmptyIndicesAndInsert() {
        var board = makeBoard([
            [2, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertEqual(board.emptyIndices.count, 15)
        XCTAssertFalse(board.isFull)

        board.insert(4, at: 5)
        XCTAssertEqual(board.cells[5], 4)
        XCTAssertEqual(board.emptyIndices.count, 14)

        // 非空格不允许覆盖
        board.insert(8, at: 5)
        XCTAssertEqual(board.cells[5], 4)
    }

    func testSpawnValueIsTwoOrFour() {
        for _ in 0..<200 {
            let value = GameBoard.randomSpawnValue()
            XCTAssertTrue(value == 2 || value == 4, "新方块只能是 2 或 4，实际为 \(value)")
        }
    }

    // MARK: - 胜利 / 失败

    func testHasWon() {
        let board = makeBoard([
            [2048, 2, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(board.hasWon)
        XCTAssertFalse(makeBoard([[1024, 2, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]]).hasWon)
    }

    func testGameOverWhenFullAndNoMerge() {
        let board = makeBoard([
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2]
        ])
        XCTAssertTrue(board.isFull)
        XCTAssertFalse(board.canMove)
        XCTAssertTrue(board.isGameOver)
        XCTAssertFalse(board.moved(.left).changed)
    }

    func testCanMoveWhenFullButMergeable() {
        let board = makeBoard([
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 4]
        ])
        XCTAssertTrue(board.isFull)
        XCTAssertTrue(board.canMove)
        XCTAssertFalse(board.isGameOver)
        XCTAssertTrue(board.moved(.right).changed)
    }
}
