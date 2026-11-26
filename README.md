<p align="center">
  <img src="docs/images/logo.png" width="96" alt="nap 的黄色计时器 logo">
</p>

<h1 align="center">nap · 休息一下</h1>

<p align="center">认真工作，也要好好休息。</p>

nap 是住在 Mac 菜单栏里的小计时器。写代码、赶方案时，它会按你设好的节奏提醒：该看看远处，慢慢眨几下眼睛啦。默认工作 20 分钟、休息 20 秒；时间你来定，这一小会儿留给眼睛。

奶油色的背景、黄色的计时器，还有按下去会轻轻下沉的按钮。希望每次提醒，都像桌边一张友好的小纸条。

## 让它替你记着

- **按自己的节奏休息**：提醒间隔和休息时长都能自定义，也可以随时点「现在休息一下」。
- **上班提醒，下班安静**：设置每天几点到几点、一周哪几天生效，也支持跨夜时段。
- **收起来，继续陪着你**：点击最小化、关闭窗口或按 `⌘M`，就收进菜单栏，计时继续。
- **小窗也舒服**：窗口缩小时自动调整布局，倒计时和主要操作一直看得见；设置可在原生弹出面板里调整。
- **有声，或者安静一点**：休息时可以叮一声，也可以关闭提示音。倒计时结束后面板自动关闭，想再等一会儿就延后 5 分钟。
- **记下每一份小假期**：看看今天休息了几次、累计多久。设置和记录都保存在本机，无需账号。

调整提醒间隔会保留本轮已经专注的时间。例如已工作 5 分钟，把间隔从 20 改成 30 分钟，就还剩 25 分钟。休息时长的修改从下一次休息生效。

## 看看它的样子

![nap 的原生 macOS 主界面](docs/images/reminder.png)

<table>
  <tr>
    <td align="center"><img src="docs/images/compact.png" width="460" alt="nap 的紧凑窗口"><br>窗口小一点，也能好好休息。</td>
    <td align="center"><img src="docs/images/rest.png" width="400" alt="nap 的休息倒计时面板"><br>不用盯着倒计时，把目光留给远处。</td>
  </tr>
</table>

## 在 Mac 上用起来

支持 **Apple Silicon Mac，macOS 13 或更新版本**。

1. [下载最新安装包][macos-download]并解压。
2. 将 `休息一下.app` 拖进「应用程序」文件夹后打开。

如果想从源码构建，需要 Xcode Command Line Tools 和 **Node.js 18+**。构建脚本按当前 Mac 的架构生成安装包，当前已验证 Apple Silicon。

```sh
git clone https://github.com/m0ck1ng/nap.git
cd nap
npm run build:mac
open "dist/休息一下.app"
```

无需安装 npm 依赖。构建完成后，可以把 `dist/休息一下.app` 拖进「应用程序」文件夹；ZIP 安装包也会生成在 `dist/`。本地构建使用本机签名，尚未做 Apple 公证。

系统通知可在应用里主动开启。最小化和关闭窗口会继续提醒，从菜单栏选择「退出」才会停止。电脑睡眠期间不提醒，唤醒或重新启动后开始新的工作周期。

## 先在浏览器里看看

```sh
npm run dev
```

打开 <http://127.0.0.1:5173>。浏览器预览和 macOS 应用各自保存设置；日常后台提醒请使用原生应用。

## 一起改进 nap

源码、测试和构建说明见 [开发指南](docs/DEVELOPMENT.md)。产品规则记录在 [PRODUCT.md](PRODUCT.md)，配色与组件约定在 [DESIGN.md](DESIGN.md)。

应用内嵌 Nunito 和 Literata 字体，感谢字体作者。许可信息见 [第三方说明](THIRD_PARTY_NOTICES.md)。

[macos-download]: https://github.com/m0ck1ng/nap/releases/latest/download/nap-macOS-AppleSilicon.zip
