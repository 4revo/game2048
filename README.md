# 2048（SwiftUI 原生 iOS）+ GitHub Actions 自动出 IPA

一个从零手写的原生 iOS 2048 小游戏：Swift + SwiftUI，纯函数合并算法 + XCTest 覆盖，
并通过 **GitHub Actions 的 macOS runner** 编译、打包出可直接下载的 `.ipa`。

> 本地是 Windows / 没有 Mac / 没有 Xcode 完全没问题：所有 `xcodebuild` 都在云端 runner 上执行。

---

## 1. 目录结构

```
.
├── 2048.xcodeproj/                      # 标准 Xcode 工程（xcodebuild 可直接识别）
│   ├── project.pbxproj
│   ├── project.xcworkspace/
│   │   └── contents.xcworkspacedata
│   └── xcshareddata/xcschemes/
│       └── 2048.xcscheme                # 共享 Scheme，CI 用 -scheme 2048
├── 2048/
│   ├── App/
│   │   └── Game2048App.swift            # @main 入口
│   ├── Models/
│   │   └── GameBoard.swift              # 纯逻辑棋盘（4x4、合并、计分、判负）
│   ├── ViewModels/
│   │   └── GameViewModel.swift          # 连接 SwiftUI、动画方块、触觉反馈
│   ├── Views/
│   │   ├── GameView.swift               # 主界面 + 手势 + 弹窗
│   │   ├── BoardView.swift              # 棋盘布局
│   │   └── TileView.swift               # 方块 + 配色表
│   ├── Resources/
│   │   └── Assets.xcassets/
│   │       ├── AppIcon.appiconset/      # 1024x1024 占位图标
│   │       └── AccentColor.colorset/
│   └── Info.plist
├── 2048Tests/
│   └── GameBoardTests.swift             # XCTest：合并规则 / 四方向 / 判负
├── .github/workflows/
│   └── build-ipa.yml                    # 核心：出 IPA
├── scripts/
│   └── pack-ipa.sh                      # 把 .app 打成 Payload/*.ipa
├── .gitignore
└── README.md
```

关键参数：

| 项 | 值 |
| --- | --- |
| Bundle ID | `com.aurora.game2048` |
| 部署目标 | iOS 17.0 |
| Swift 版本 | `SWIFT_VERSION = 5.0`（Swift 5 / 6 编译器均兼容） |
| 设备 | iPhone + iPad（`TARGETED_DEVICE_FAMILY = 1,2`） |
| 构建配置 | Release / `-sdk iphoneos` |

---

## 2. 把代码推到 GitHub

在 Windows 的 PowerShell / CMD / Git Bash 里执行（把 `<你的账号>`、`<仓库名>` 换成自己的）：

```bash
# 1) 进入本工程目录
cd 路径\到\2048

# 2) 初始化仓库并提交
git init
git add .
git commit -m "feat: 2048 SwiftUI game with GitHub Actions IPA pipeline"

# 3) 关联远端（先在 GitHub 网页上新建一个空仓库，不要勾选 README）
git branch -M main
git remote add origin https://github.com/<你的账号>/<仓库名>.git

# 4) 推送
git push -u origin main
```

> 如果 `git push` 提示要密码：GitHub 已不支持账号密码，请用 Personal Access Token
> （Settings → Developer settings → Personal access tokens）当密码，或用 GitHub Desktop / SSH。

推送成功后，仓库的 **Actions** 标签页会自动出现 `Build 2048 IPA` 工作流并开始第一次构建。

---

## 3. 手动触发构建

1. 打开仓库 → 顶部 **Actions**。
2. 左侧选择 **Build 2048 IPA**。
3. 右上角 **Run workflow** 下拉：
   - `xcode_version`：留空 = 自动使用 runner 上最新的 Xcode；也可以填 `16.2` 之类精确版本。
   - `export_method`：只在配置了签名 Secrets 时才生效，默认 `ad-hoc`。
4. 点击绿色 **Run workflow**，等 `Build IPA` 这个 job 变绿。

工作流有两个 job：

- `Unit Tests`：在 iOS 模拟器上跑 `xcodebuild test`，验证合并算法。
- `Build IPA`：编译 Release 真机包 → 打未签名 IPA → （可选）签名 IPA → 上传产物。

---

## 4. 在哪里下载 IPA

**方式 A：Actions 构建产物（最常用）**

1. 进入这次 workflow run 的详情页。
2. 页面底部 **Artifacts** 区域下载：
   - `2048-unsigned-ipa` → 解压得到 `2048-unsigned.ipa`（未签名，默认就有）
   - `2048-signed-ipa` → 只有在配置了签名 Secrets 时才会出现
3. 产物默认保留 30 天。

> 手机端直接点下载会拿到一个 `.zip`，iOS 无法直接解压成 ipa；
> 建议在电脑上下载、解压出 `.ipa` 后再传回手机（微信/QQ/隔空投送/网盘均可）。

**方式 B：GitHub Release（打 tag 后）**

```bash
git tag v1.0.0
git push origin v1.0.0
```

工作流会把 `2048-unsigned.ipa`（以及存在时的 `2048-signed.ipa`）自动挂到该 tag 的 Release 上，
在仓库 **Releases** 页面即可长期下载。

---

## 5. 安装到 iPhone（侧载签名）

未签名 IPA 必须用自己的 Apple ID 重签后才能装。下面三种任选其一。

### 5.1 爱思助手（Windows 最省事）

1. 电脑安装爱思助手，USB 连接 iPhone，信任此电脑。
2. `工具箱` → `IPA 签名`，把下载的 `2048-unsigned.ipa` 拖进去。
3. 使用自己的 Apple ID 签名（免费 ID 也可以，有效期 7 天）。
4. 签名完成后点 `安装`，或在 `我的设备 → 应用` 里导入安装。
5. 首次启动如果闪退：`设置 → 通用 → VPN与设备管理`，信任你的开发者证书。

### 5.2 Sideloadly（Windows / macOS 通用）

1. 下载安装 [Sideloadly](https://sideloadly.io/)，装好 iTunes（Windows 需要）。
2. 连接 iPhone，把 `2048-unsigned.ipa` 拖进 Sideloadly 窗口。
3. `Apple account` 填自己的 Apple ID；`Bundle ID` 可留空，也可改成唯一的
   （如 `com.yourname.game2048`，避免与他人冲突）。
4. 点 `Start`，输入 Apple ID 密码（部分账号需要 App 专用密码）。
5. 完成后到 iPhone `设置 → 通用 → VPN与设备管理` 信任证书。

### 5.3 SideStore / AltStore（免电脑，长期自签）

1. 先按 SideStore 官方文档完成一次电脑端配对（Windows 用 `iloader` / `AltServer`）。
2. 把 `2048-unsigned.ipa` 传到手机（iCloud 云盘 / 文件 App 均可）。
3. 打开 SideStore → `My Apps` → 左上角 `+` → 选择该 IPA。
4. 输入 Apple ID 完成签名安装；之后每 7 天在 SideStore 里刷新一次签名。

> 免费 Apple ID：有效期 7 天、最多 3 个 App、需要每 7 天续签。
> 付费开发者账号（$99/年）：有效期 1 年。

---

## 6. （可选）让 CI 直接产出已签名 IPA

未配置时这一步**自动跳过，不会让工作流失败**。在仓库
`Settings → Secrets and variables → Actions → New repository secret` 添加：

| Secret | 是否必需 | 说明 |
| --- | --- | --- |
| `P12_BASE64` | 是 | `.p12` 证书的 base64 字符串 |
| `P12_PASSWORD` | 是 | 导出 `.p12` 时设置的密码 |
| `MOBILEPROVISION_BASE64` | 是 | `.mobileprovision` 描述文件的 base64 字符串 |
| `TEAM_ID` | 建议 | 10 位 Team ID（钥匙串/开发者后台可见） |
| `BUNDLE_ID` | 可选 | 默认 `com.aurora.game2048`，与描述文件里的 App ID 必须一致 |
| `SIGNING_IDENTITY` | 可选 | 默认 `Apple Distribution`；老证书可能是 `iPhone Distribution` |
| `KEYCHAIN_PASSWORD` | 可选 | 临时钥匙串密码，不填则随机生成 |

生成 base64（Windows PowerShell）：

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("cert.p12")) | Set-Clipboard
[Convert]::ToBase64String([IO.File]::ReadAllBytes("profile.mobileprovision")) | Set-Clipboard
```

macOS / Linux：

```bash
base64 -i cert.p12 | pbcopy            # macOS
base64 -w 0 cert.p12 > cert.b64        # Linux
```

注意：

- 描述文件里的 **App ID 必须和 `BUNDLE_ID` 完全一致**（或在描述文件里用通配符 `com.aurora.*`）。
- `ad-hoc` 方式导出要求描述文件里**已包含目标 iPhone 的 UDID**。
- 免费个人账号一般无法导出 `ad-hoc`，建议仍用未签名 IPA + 本机侧载。

---

## 7. 本地（Windows）能做什么、不能做什么

| 操作 | 可行 |
| --- | --- |
| 写代码、跑 `git`、看 workflow | ✅ |
| `xcodebuild archive` / `xcodebuild test` | ❌ 需要 macOS + Xcode，交给 Actions |
| 打开 `.xcodeproj` | ❌ 需要 Xcode；在 Mac 上可直接打开 |

想在 Mac 上跑：

```bash
xcodebuild test -project 2048.xcodeproj -scheme 2048 \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

---

## 8. 游戏规则实现说明

- 4×4 棋盘，开局随机生成 2 个方块。
- 一次移动里每个方块**最多合并一次**：`[2,2,4,0]` 向左 = `[4,4,0,0]`，不会连锁合成 8。
- 有效移动后随机空格生成新方块：90% 为 `2`，10% 为 `4`。
- 无效移动：不生成新方块、不加分、不触发动画。
- 得分累加；最高分用 `@AppStorage("bestScore")` 持久化。
- 拼出 2048 弹胜利提示，可选择「继续游戏」或「重新开始」。
- 棋盘填满且四周无可合并时弹 Game Over。
- 顶部有分数 / 最高分 / 重新开始按钮，棋盘支持 `DragGesture` 滑动（22pt 阈值防误触）
  并配有 `UIImpactFeedbackGenerator` 触觉反馈。

---

## 9. 已知限制

1. **未签名 IPA 不能直接安装**，必须经过 SideStore / 爱思 / Sideloadly 重签，且免费证书 7 天过期。
2. `macos-latest` 上的 Xcode 版本由 GitHub 决定，未来 SDK 升级可能需要微调 `IPHONEOS_DEPLOYMENT_TARGET`。
3. 签名步骤依赖手动上传的证书 / 描述文件，证书过期或 UDID 未注册会导致 `Archive signed app` 失败
   （未签名 IPA 不受影响，因为它在那之前就已经上传）。
4. AppIcon 是脚本生成的占位图（无文字，仅配色块），上架 App Store 前请替换为自己的设计稿。
5. 没有做 App Store 提审所需的隐私清单（`PrivacyInfo.xcprivacy`）——纯本地游戏，自签安装不受影响。
