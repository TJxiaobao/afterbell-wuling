# 等等我啊 · 第四遍铃声 0.5.1

打开 AfterBell/project.godot。工程使用 Godot 4.8 stable、Forward+、每秒 60 次物理更新和 1440 × 900 的基准界面。第一次导入时等材质、字体和声音缓存完成。图形核验需要支持 Forward+ 的设备。

## 本地运行

在解压目录中执行下列命令，按本机安装位置替换 godot。

```sh
godot --headless --path AfterBell --editor --import
godot --headless --path AfterBell --script res://tests/rounds.gd
godot --path AfterBell --resolution 1280x800 --script res://tests/inputs.gd
mkdir -p shots
godot --path AfterBell --resolution 1440x900 -- --photo "$PWD/shots"
godot --path AfterBell
```

rounds.gd 从教室沿导航路线移动，分别验证单人、合作与对抗的关键交互。关卡路线通过导航点推进，显形与屏息按物理帧计时。独立用例检查三幕触发、提前退场、冷却、攻击、瞬移、跳落、器物、救援、推桌、摔门和结局。inputs.gd 在真实窗口验证鼠标、键盘、调频和琴键输入。拍照模式在游戏场景设置姿态和进度，等渲染结束后直接保存画面。

## 工程分工

- plan.gd 描述两层平面、障碍、楼梯与交互点。rules.gd 处理随机谜底、章节、角色动作、伤害、追猎、物品、结局与状态序列化。
- game.gd 连接菜单、输入、角色视角、笔记与结局。drawing.gd 绘制手绘地图、转轮、调频器和键盘。
- school.gd 加载模型、材质和灯光，按规则状态更新漂浮、镜面、雾、粒子与手持道具。school.gdshader 负责表面，veil.gdshader 负责屏幕效果。
- sound.gd 分层混音，按距离调整收音机、灯管和呼吸。广播完整台词目前在字幕中。工程保留原有短呼声，暂缺完整广播和镜前对白配音。
- room.gd 使用 ENet。服务器负责裁定，通常每秒发送 30 次输入，方向或按键改变时立即发送，状态每秒更新 20 次。组队、选章和房间密码在大厅确认，版本标记为 -050r。默认游戏端口为 UDP 28661。

## 移动与重连

- net_motion.gd 在独立的角色副本上复用 rules.gd 的速度、姿态、楼梯和碰撞计算。服务端回传已模拟的输入序号后，客户端只重放尚未确认的输入，渐进修正小偏差。连续 400 毫秒没有收到状态时停止推算。受伤、抓取、击倒、藏身和战斗硬直以服务器为准。
- 其他角色按服务端物理帧号插值显示，缓冲约 75 毫秒，缺帧时最多沿原速度延伸 4 帧。服务器仍直接判定碰撞、交互、道具和伤害。
- 兼容 0.5.0 的 RPC 签名和握手。输入标志低 5 位保留按钮，高位是序号。状态包末尾追加确认序号。旧服务端没有确认序号时，按测得的往返延迟估算。
- 对局中断线或连续 3.5 秒没有收到更新时，客户端会重试连接。launch 的单人扩展携带原角色 ID 和本局随机凭证。凭证只保存在内存中，重连时同时校验房间号。服务器将新连接绑定到原来的角色，再发完整对局状态。该机制不提供传输加密。对局结束、离开或保留超过 30 秒会结束恢复资格。
- F3 显示网络和帧率数据。客户端与服务器日志里的 NET 行包含时间、局号和角色 ID，便于对照掉线前后的情况。分享日志前请遮盖服务端启动时显示的房间号。

## 三人网络测试

完成工程导入后，在仓库根目录执行以下命令。仅依赖 Python 3 标准库和 Godot。测试使用本机 UDP 39875 至 39878，端口占用时可加 `--port 39900` 换一组。

```sh
python3 Tools/network_lab.py --godot godot
```

三个客户端分别直连、双向各增加 30 毫秒、双向各增加 30 毫秒且周期性丢弃 300 毫秒的下行数据。每人做 13 次走停。local_ms 是按键到首次检测到本机移动的物理帧采样值，server_ms 是首次收到服务端位置变化的时间。remote_step_m 是按每秒 60 帧计算的队友最大单步显示位移。数据不包含视频输出或屏幕响应时间。随后第三个客户端断网 10 秒，三个进程均须输出 PASS network，且第三个恢复原角色后还能移动。

## 追逐和异象

单人和合作由服务端 rules.gd 的 ghost_active() 判断真身能否行动。只有第二章的 manifest 倒计时大于零或第三章合闸后才会放行。trip() 只在真人对抗中释放鬼。导演状态与剩余时间通过 compact() 每秒同步 20 次。七个角色的基础状态数据共 1196 字节，不含每位玩家的输入确认序号、消息头和事件。

- vision 控制远廊、镜前、窗边和琴房的幻影。它们不进入攻击、恐惧、追逐配乐或位置暴露逻辑。琴房的信件界面延后一秒显示，剧情进度在按对最后一键时立即保存。
- 第二章第一次播完磁带或十秒内踩碎两处玻璃，会调用 emerge()。withdraw() 会取消正在进行的攻击，清除寻路和搜查状态，开始 75 秒冷却。转到第三章时会立即结束剩余的显形时间。
- 第三章装栓和拉闸是两次独立操作。拉闸会启动 90 秒计时，开放黑雾瞬移和持续追逐。真人对抗沿用原有技能时序。

## 可选的资源重建

生成好的资源已随工程提供。新增的粉笔、叹息、短电流和耳鸣声直接存放在 sfx 下，重建旧资源时请保留这四个 WAV。需要修改生成器时，在解压目录执行下列命令。Tools/sfx.py 会读取 AfterBell/sfx/wait.wav，保留工程内原有录音。Tools/gen_assets.py 会写入模型和材质。生成后重新导入。

```sh
python3 -m venv .venv
.venv/bin/python -m pip install numpy
.venv/bin/python Tools/sfx.py
.venv/bin/python Tools/qc_audio.py
.venv/bin/python Tools/gen_assets.py
godot --headless --path AfterBell --editor --import
```

## 导出与联机复测

预设 Mac、Windows、Server 引用了工程旁边 engine/templates 中的 4.8 发布模板。可改为本机模板路径，或安装相同版本的官方导出模板并清空自定义模板栏。先创建 builds/mac、builds/win 和 builds/linux。Server 启用 dedicated_server。发布时将 Notices 放入各平台目录，服务端另带 start.sh。测试脚本不打入发布包。

在三个终端分别启动服务端和两个脚本玩家。测试用的六位口令只用于本机验证。

```sh
godot --headless --path AfterBell -- --server --port 38267 --pin 473611
godot --headless --path AfterBell --script res://tests/live.gd -- 1 38267
godot --headless --path AfterBell --script res://tests/live.gd -- 2 38267
```

两端应输出三次命中和相同的结局。测试结束后关闭服务端。六人测试的入口为 test_peer.gd，通过 --probe 指定席位，支持专服、本机房和合作模式。发布验证还会分别从 Windows 和 Linux 导出包读取 AfterBell.pck，在独立目录重新导入源码并运行规则检查。

## 六人连章回归

在第一个终端用上述服务端命令将端口改为 38268。再打开六个终端，分别执行下列客户端命令，将末尾的席位 1 换为对应的 1 至 6。

```sh
godot --headless --path AfterBell --script res://tests/campaign_net.gd -- 1 38268
```

六名学生使用合作模式。领队按共享线索解谜，在广播站的桌下屏息，其他五人到西门集合。合闸后，领队用相机反击，跑回一楼。六端都要记录走廊闪影、关门、镜前异象、录音结束显形、屏息退场、琴房凝视、拉闸追逐和瞬移，最后收到六人从西门离校的真结局。测试使用普通玩家的移动和交互接口，保留服务端的真实时间和攻击判定。
