# 等等我啊 · 第四遍铃声

**雾岭中学 0.5.0**　｜　Godot 4.8　｜　单人故事 · 2 至 6 人联机 · 自由探索

晚自习结束后，教室的门从外面锁上了。班长把钥匙留在铁盒里，墙上的钟停在了十年前。你们得在第四遍铃声响起时，决定要不要回头等那个掉队的同学。

## 启动游戏

1. 用 Godot 4.8 标准版导入 [AfterBell/project.godot](AfterBell/project.godot)。
2. 等待模型、声音和字体首次导入完成，按 F5 运行。游戏需要支持 Forward+ 的显卡。
3. 初次游玩可以从「故事闯关」进入第一章，也可以选「自由探索」熟悉学校。画面有突然闪白和贴脸效果，建议先调低音量。

联机时，房主可以选合作闯关或真人对抗。异地开房需要独立服务器，默认游戏端口为 UDP 28661。所有玩家和服务器需使用同一版本。

## 文件与说明

- [游戏操作、联机和通关提示](AfterBell/README.md) 含剧情谜底与结局提示。
- [开发与测试](AfterBell/DEVELOPMENT.md) 介绍地图、三章事件、联机同步和 Mac、Windows、Linux 服务端导出。
- [资源工具](Tools/) 用于重新生成模型和声音。仓库已包含运行资源，试玩无需安装 Python。
- [第三方许可](AfterBell/Notices/) 包含 Godot 和 Ma Shan Zheng 字体的许可。

## 本地规则测试

在仓库根目录运行以下命令，将 `godot` 换成本机 Godot 4.8 的可执行文件路径。

```sh
godot --headless --path AfterBell --editor --import
godot --headless --path AfterBell --script res://tests/rounds.gd
```

仓库内提供源码和测试。预编译安装包、引擎、个人部署配置和正式房间信息均不随仓库分发。
