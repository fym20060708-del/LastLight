# 最后一盏灯：没有寄出的第二封信

一款 Windows 单机手绘悬疑游戏。林晚回到旧屋，收到一段她从未说过、却用她自己声音录下的警告。通过唯一一盏灯，调查三处空间，找回姐姐失踪当晚的真相。

## 下载游玩

**[下载 Windows 试玩版 v4](https://github.com/fym20060708-del/LastLight/releases/download/v4.0.0/LastLight-v4-Windows.zip)** · [发布说明](https://github.com/fym20060708-del/LastLight/releases/tag/v4.0.0)

下载后完整解压，双击 `LastLight.exe`。EXE 和 PCK 必须保留在同一文件夹。无需安装 Godot，无需联网。目前提供 Windows 64 位版本。

游戏包含突然惊吓，可在标题页关闭。当前是可玩的开发版。

![游戏画面](docs/screenshots/gameplay.png)

## 操作

| 按键 | 功能 |
| --- | --- |
| WASD | 前后左右移动 |
| 空格 | 提起或放下灯 |
| E | 调查、继续对话、使用出口 |
| 1 / 2 / 3 | 调查界面选择操作 |
| J | 证据手记 |
| ESC | 暂停或返回 |
| F11 | 全屏切换 |

## 本版内容

- 三处相连空间、12 个调查物件、两个结局。
- 53 条关键台词使用新女声，音频随游戏打包。
- 角色全身转向、腿部步态、弯腰提放灯及裤腿透明空隙修复。
- 自动存档、证据原文回看、可关闭的剧情惊吓。

[完整更新说明](README-V4.md) · [玩法与开发说明](docs/DEVELOPMENT.md)

## 编辑工程

使用 Godot **4.6.3** 导入根目录 `project.godot`，按 F5 运行。工程包含所需美术和配音素材，不需要下载语音模型即可运行。

在项目根目录执行：

```powershell
godot --headless --editor --import --quit
godot --path . --script tests/v2_playthrough.gd
godot --path . --script tests/v2_voice.gd
godot --path . --script tests/leg_opacity.gd
```

模型权重、Python 推理环境、Godot 编辑器、缓存和旧配音未加入仓库。可执行试玩包通过 Releases 单独提供。

## 素材与配音来源

美术使用 imagegen 制作；关键配音使用 Qwen3-TTS 的 Serena 内置女声，无真人声音克隆。模型只用于制作，游戏运行时不调用 AI 服务。

[配音来源与制作记录](tools/VOICE-NOTICE.md) · [Godot 引擎许可](LICENSE_GODOT.txt)
