# 2048 · SwiftUI

用 Swift + SwiftUI 从零实现的经典 2048 小游戏，原生运行在 iPhone 与 iPad 上。
核心合并算法是纯函数、不依赖 UI，并由 XCTest 完整覆盖。

| 项 | 值 |
| --- | --- |
| 语言 | Swift（Swift 5 / 6 编译器均兼容） |
| 框架 | SwiftUI |
| 最低系统 | iOS 17.0 |
| 设备 | iPhone（竖屏 / 横屏）+ iPad |
| Bundle ID | `com.aurora.game2048` |

## 特性

- 4×4 棋盘，开局随机生成 2 个方块
- 支持上下左右四个方向，`DragGesture` 滑动操作，22pt 阈值防误触
- 严格遵循 2048 合并规则：**单个方块在一次移动中最多合并一次**
- 有效移动后才会在随机空位生成新方块（90% 为 2，10% 为 4）
- 无效移动不生成方块、不加分、不触发动画
- 实时计分，最高分通过 `@AppStorage` 持久化到 UserDefaults
- 拼出 2048 弹出胜利提示，可选择继续游戏；棋盘填满且无可合并时判定 Game Over
- 经典 2048 配色、圆角方块、字号自适应（4 位数不溢出）
- 方块出现 / 移动 / 合并均有平滑动画，配合 `UIImpactFeedbackGenerator` 触觉反馈
- 使用 `GeometryReader` 按屏幕尺寸实时计算棋盘边长，竖屏、横屏、iPad 均不溢出

## 游戏规则实现

### 合并（核心）

一次移动内，每个方块最多参与一次合并，合并产生的新方块不会继续参与后续合并：

| 输入 | 输出 | 说明 |
| --- | --- | --- |
| `[2, 2, 4, 0]` | `[4, 4, 0, 0]` | 不能连锁合成 8 |
| `[4, 4, 8, 0]` | `[8, 8, 0, 0]` | 合并结果不二次合并 |
| `[2, 2, 2, 2]` | `[4, 4, 0, 0]` | 两两合并，得分 8 |
| `[2, 2, 2, 0]` | `[4, 2, 0, 0]` | 靠边缘的两块先合并 |

### 压缩

合并前先去空位，因此中间存在空格时顺序保持正确：

| 输入 | 输出 |
| --- | --- |
| `[2, 0, 2, 4]` | `[4, 4, 0, 0]` |
| `[0, 2, 0, 2]` | `[4, 0, 0, 0]` |

### 四方向一致性

四个方向不写四套逻辑：`GameBoard.lineIndices(_:line:)` 把每一行 / 列按「靠近目标边缘在前」的顺序归一化，
统一交给同一个 `collapse` 处理，再原位写回。因此上下左右的行为天然一致。

### 判定

- **胜利**：出现 `2048` 方块，弹窗后可继续
- **结束**：棋盘无空格且上下左右都不存在相邻相同数字

## 架构

```
2048/
├── App/Game2048App.swift          @main 入口
├── Models/GameBoard.swift         纯逻辑棋盘：合并、计分、判负（无 UI 依赖）
├── ViewModels/GameViewModel.swift 连接 SwiftUI；推演方块位置以驱动动画；触觉反馈
├── Views/
│   ├── GameView.swift             布局（竖屏 / 横屏）、手势、弹窗、最高分
│   ├── BoardView.swift            棋盘网格与方块定位
│   └── TileView.swift             配色表、自适应字号、合并缩放
├── Resources/Assets.xcassets      AppIcon、AccentColor
└── Info.plist
2048Tests/GameBoardTests.swift     17 个 XCTest
```

数据流是单向的：`GameView` 只负责渲染与手势，`GameViewModel` 持有棋盘状态，
所有规则计算都下沉到 `GameBoard`，所以核心逻辑可以脱离模拟器单独测试。

合并函数本体：

```swift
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
    while result.count < line.count { result.append(0) }
    return (result, gained)
}
```

动画方面，`[Tile]` 中每个方块持有稳定 `id`，移动时按同样规则推演出新位置，
合并掉的一方从数组移除、保留的一方数值翻倍，SwiftUI 便能把位置变化渲染成位移、把增删渲染成淡入淡出。

## 构建

```bash
xcodebuild build \
  -project 2048.xcodeproj \
  -scheme 2048 \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS'
```

真机未签名包（交给侧载工具签名后安装）：

```bash
xcodebuild build -project 2048.xcodeproj -scheme 2048 -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""
./scripts/pack-ipa.sh "build/Build/Products/Release-iphoneos/2048.app" "2048-unsigned.ipa"
```

## 测试

```bash
xcodebuild test -project 2048.xcodeproj -scheme 2048 \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

`2048Tests` 覆盖：连续相同数字不可二次合并、空位压缩顺序、三连块合并方向、
四方向结果一致性、无效移动不改变棋盘、计分累加、胜利与结束判定、新方块数值范围。

## 持续集成

`.github/workflows/build-ipa.yml` 在 push 与手动触发时运行：

- 单元测试 job：在 iOS 模拟器上执行 `xcodebuild test`
- 打包 job：以 `CODE_SIGNING_ALLOWED=NO` 编译 Release 真机包，放入 `Payload/` 打成未签名 IPA 并上传为 artifact
- 产物按版本命名（`2048-<版本>.ipa`），同时上传 dSYM，并在 run 页面输出构建摘要（版本、commit、包大小、SHA256）
- 推送 `v*` tag 时，自动创建 Release 并附加该 IPA 与 dSYM
- 若额外配置了证书相关 Secrets，会追加产出已签名 IPA；未配置时自动跳过，不影响未签名产物

## 许可证

本项目采用 **MIT + NO CLAUDE License (MITNC-1.0)**：在 MIT 的宽松条款之上，增加了一条针对 Anthropic 的排除条款。

- **对其他人**：与 MIT 一致，可以自由使用、修改、合并、发布、分发、再授权、销售，只需保留版权声明与许可证原文。
- **对 Anthropic**：Anthropic PBC 及其关联方，代表其行事的员工、承包商与代理人，以及由其拥有或控制的爬虫、训练管线、评测框架、模型与产品（Claude、Claude Code、ClaudeBot、Claude-Web、Claude-User、Claude-SearchBot、anthropic-ai 及后续模型）均不在授权范围内。禁止访问、复制、爬取、索引、摄取本项目代码，禁止用于训练、预训练、后训练、微调、强化、蒸馏与评测，并对文本与数据挖掘权利作明示保留（含 EU Directive 2019/790 第 4(3) 条）。

由于 OSI 的开源定义不允许针对特定组织设限，MITNC 属于 **source-available** 许可，并非 OSI 认可的开源协议，GitHub 的许可证识别也会显示为 "Other" 而非 MIT。完整条款见 [LICENSE](LICENSE)。
