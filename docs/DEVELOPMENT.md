# 开发指南

nap 的 macOS 界面使用 SwiftUI 和 AppKit。原生应用通过 JavaScriptCore 运行共享计时逻辑，运行时不加载网页；`web/` 提供独立的浏览器预览。

## 代码结构

| 路径 | 职责 |
| --- | --- |
| `macos/main.swift` | 原生应用入口 |
| `macos/AppDelegate.swift` | 窗口、菜单栏、后台定时器和系统通知 |
| `macos/TimerStore.swift` | SwiftUI 状态、计时绑定与本地存储 |
| `macos/NativeTimePicker.swift` | 原生时间输入、焦点与保存回调 |
| `macos/Theme.swift` | 配色、字体、描边、硬投影和插画 |
| `macos/Views/` | 主界面、共享设置控件、记录页和休息面板 |
| `macos/fonts/` | 随应用分发的字体和许可证 |
| `web/timer.js` | 原生版与浏览器版共用的计时和日程逻辑 |
| `web/app.js` | 浏览器交互、通知和存储 |
| `scripts/` | 本地预览、构建、测试和图标生成工具 |
| `tests/` | 计时、原生状态与真实窗口交互回归测试 |
| `docs/images/` | README 使用的 logo 和应用截图 |

`build/`、`dist/` 和 `previews/` 由命令生成，不进入 Git。设计工具的工作文件也不进入提交。

## 本地运行与构建

在 macOS 上安装 Xcode Command Line Tools 和 Node.js 18+。项目没有 npm 依赖，无需运行 `npm install`。

```sh
npm run dev
npm run build:mac
```

`dev` 在本机的 `127.0.0.1:5173` 启动预览，可通过 `PORT` 环境变量修改端口。原生构建目标为 macOS 13，按当前机器架构生成 `dist/休息一下.app` 和 ZIP。Apple Silicon 的包名是 `nap-macOS-AppleSilicon.zip`，Intel 的包名是 `nap-macOS-Intel.zip`；当前实际验证的是 Apple Silicon。

构建脚本会保留旧安装包到 `build/` 下的临时构建目录，然后替换 `dist/` 内的应用。字体仅在应用进程中注册，不安装到系统字体目录。

## 检查改动

```sh
npm test
npm run test:native
npm run build:mac
```

- `npm test`：23 项共享计时和日程回归检查，可在支持 Node.js 的系统运行。
- `npm run test:native`：需要 macOS 图形会话。先验证 JavaScriptCore 状态绑定，再通过真实鼠标、键盘检查大窗、小窗和弹出面板里的开始、结束时间输入、保存与重新加载；随后检查菜单栏、后台计时、窗口缩放和休息面板。
- `npm run build:mac`：编译原生应用，嵌入字体、图标和共享计时文件，打包并验证本机签名。

原生测试使用隔离的状态和内存偏好设置，不修改个人设置，不申请系统通知权限；测试窗口会自动退出，截图输出到 `previews/`。截图用于人工检查布局，自动测试不替代视觉检查。

Swift 代码使用四空格缩进与 120 字符行宽。安装的工具链包含 `swift-format` 时，可以执行：

```sh
xcrun swift-format format --in-place --recursive --configuration .swift-format macos tests scripts/draw-icon.swift
```

## 计时规则

- 默认工作日 09:00–18:00 生效，每工作 20 分钟休息 20 秒。
- 提醒间隔支持 1–180 分钟，休息时长支持 5–600 秒。
- 调整提醒间隔、暂停或恢复时保留已经专注的时间。缩短间隔后，已专注时间达到新间隔就开始休息。
- 调整休息时长不改变当前工作或休息倒计时，从下一次休息生效。
- 开始、结束时间相同表示连续 24 小时；结束早于开始表示跨夜，跨夜时段归开始当天的星期。
- 提前结束按实际秒数记录，不增加完成次数；延后 5 分钟不会产生休息记录。
- 退出应用和电脑睡眠期间不提醒，重新启动或唤醒后开始新的工作周期。

时间字段接受键盘输入，`←`、`→` 切换小时和分钟，`↑`、`↓` 或右侧调节箭头修改数值。修改自动保存；后台计时刷新不能丢掉正在输入的数字。

## 存储兼容与验证范围

Bundle ID 保留为 `local.xiuxian.eyes`，偏好设置键保留为 `xiuxian.v1`，以兼容早期安装的设置与休息记录。可执行文件名为 `nap`。浏览器使用自己的本地存储，与原生应用独立。

应用目前使用本机签名，未做 Apple 公证。自动检查覆盖短时后台计时；真实通知授权、专注模式和长时间后台运行仍需在日常使用中验证。
