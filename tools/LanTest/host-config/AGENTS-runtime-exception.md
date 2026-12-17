## Warcraft 自动测试例外

- War3Lib 启动器、LanTest CLI 和 YDWE 内部 `-auto` 入房可按 `war3-runtime-test` 技能使用。无人值守测试不回退到通用桌面控制、SendKeys 或旧 Python/war3auto；确需真实窗口交互仍须按全局规则申请本次授权。
- **免申请的私有 UI 测试** 仅限 LanTest A/B 队列本次自有客户端。可用正式 `-MousePlan` 定向移动、悬停、左右击及等待，可用 `Start-VisualTest.ps1` 读取游戏 OpenGL 后缓冲截图。按 `war3-runtime-test` 执行，无需另行申请 Computer Use。目标不明、私有焦点异常或卡住即停发，禁止切回真实桌面重试。
- **仍需当次同意** 操作手动魔兽、其他应用或真实桌面，枚举、激活、移动、截图真实窗口，切换桌面，读取或控制真实鼠标和前台焦点，真实按键、输入法及其他原生输入。拖拽、滚轮、键盘等不在当前虚拟鼠标例外内，不能改用其他工具绕过。
- 无人值守测试默认通过共享 A/B 队列（`Start-LanTest.ps1 -Automated -OwnerId <任务标识>`）分配环境，同一环境禁止绕过队列；全忙或存在人工/未知归属游戏时等待（超时记 `DEFERRED`），不要求用户关闭魔兽。
- 自动测试完成、失败或超时后，由本次拥有者经 `Codex-War3-StopTest` 按匹配 `OwnerId` 与 PID/创建时间只清理本次房主并保存日志；严禁结束人工或未知归属进程。
- 以 `result.json`、`cleanup.json`、客户端日志完成标记及断言/OOS 证据验收，不以进程启动或 `FINISHED` 队列状态判通过。
