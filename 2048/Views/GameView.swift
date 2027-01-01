import SwiftUI

/// 游戏主界面。
///
/// 布局用 `GeometryReader` 按屏幕尺寸实时计算棋盘边长，
/// 因此 iPhone 竖屏 / 横屏、iPad 都不会溢出。
struct GameView: View {
    @StateObject private var viewModel = GameViewModel()
    /// 最高分：用 @AppStorage 持久化到 UserDefaults。
    @AppStorage("bestScore") private var bestScore = 0

    var body: some View {
        GeometryReader { proxy in
            let isLandscape = proxy.size.width > proxy.size.height
            let side = boardSide(for: proxy.size, isLandscape: isLandscape)

            ZStack {
                AppTheme.background.ignoresSafeArea()

                if isLandscape {
                    HStack(spacing: 28) {
                        board(side: side)
                        sidePanel
                            .frame(width: min(proxy.size.width * 0.32, 280))
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height)
                } else {
                    VStack(spacing: 14) {
                        header
                        board(side: side)
                        hint
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
                }
            }
            .onChange(of: viewModel.score) { _, newValue in
                if newValue > bestScore {
                    bestScore = newValue
                }
            }
            .alert(
                viewModel.alert?.title ?? "",
                isPresented: isAlertPresented,
                presenting: viewModel.alert
            ) { alert in
                switch alert {
                case .win:
                    Button("继续游戏") { }
                    Button("重新开始", role: .destructive) { newGame() }
                case .gameOver:
                    Button("重新开始") { newGame() }
                }
            } message: { alert in
                Text(alert.message(score: viewModel.score, bestScore: max(bestScore, viewModel.score)))
            }
        }
    }

    // MARK: - 子视图

    private func board(side: CGFloat) -> some View {
        BoardView(tiles: viewModel.tiles, side: side)
            .contentShape(Rectangle())
            .gesture(dragGesture)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text("2048")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(AppTheme.titleText)
            Spacer(minLength: 4)
            scoreBadge(title: "分数", value: viewModel.score)
            scoreBadge(title: "最高", value: bestScore)
            restartButton
        }
    }

    private var sidePanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("2048")
                .font(.system(size: 40, weight: .heavy, design: .rounded))
                .foregroundStyle(AppTheme.titleText)
            HStack(spacing: 10) {
                scoreBadge(title: "分数", value: viewModel.score)
                scoreBadge(title: "最高", value: bestScore)
            }
            HStack(spacing: 10) {
                restartButton
                Text("重新开始")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.titleText.opacity(0.8))
            }
            hint
            Spacer(minLength: 0)
        }
    }

    private func scoreBadge(title: String, value: Int) -> some View {
        VStack(spacing: 1) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.75))
            Text("\(value)")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
        }
        .frame(minWidth: 60)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(AppTheme.board)
        )
    }

    private var restartButton: some View {
        Button(action: newGame) {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(AppTheme.board)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("重新开始")
    }

    private var hint: some View {
        Text("滑动或拖拽移动方块 · 相同数字合并 · 拼出 2048")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(AppTheme.titleText.opacity(0.6))
            .lineLimit(2)
            .multilineTextAlignment(.center)
    }

    // MARK: - 手势

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 18)
            .onEnded { value in
                let threshold: CGFloat = 22
                let dx = value.translation.width
                let dy = value.translation.height
                // 位移太小视为误触，直接忽略。
                guard max(abs(dx), abs(dy)) >= threshold else { return }
                if abs(dx) >= abs(dy) {
                    viewModel.move(dx > 0 ? .right : .left)
                } else {
                    viewModel.move(dy > 0 ? .down : .up)
                }
            }
    }

    // MARK: - 布局计算

    private func boardSide(for size: CGSize, isLandscape: Bool) -> CGFloat {
        if isLandscape {
            let byHeight = size.height - 56
            let byWidth = size.width - 360
            return max(120, min(byHeight, byWidth))
        }
        let byHeight = size.height - 210
        let byWidth = size.width - 32
        return max(120, min(byHeight, byWidth))
    }

    /// 把 `viewModel.alert: GameAlert?` 桥接成新版 alert API 需要的 `Binding<Bool>`。
    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { viewModel.alert != nil },
            set: { presented in
                if !presented { viewModel.alert = nil }
            }
        )
    }

    private func newGame() {
        viewModel.startNewGame()
    }
}

private extension GameAlert {
    var title: String {
        switch self {
        case .win: return "🎉 你赢了！"
        case .gameOver: return "游戏结束"
        }
    }

    func message(score: Int, bestScore: Int) -> String {
        switch self {
        case .win: return "已经拼出 2048，可以继续挑战更高分。"
        case .gameOver: return "本局得分 \(score)，最高分 \(bestScore)。"
        }
    }
}

#Preview("竖屏") {
    GameView()
}
