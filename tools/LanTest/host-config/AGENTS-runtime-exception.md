## Warcraft 自动测试例外

- War3Lib 启动器、LanTest CLI 和 YDWE 内部 `-auto` 入房可按 `war3-runtime-test` 技能使用。无人值守测试不回退到通用桌面控制、SendKeys 或旧 Python/war3auto；确需真实窗口交互仍须按全局规则申请本次授权。
- 无人值守测试默认通过共享 A/B 队列（`Start-LanTest.ps1 -Automated -OwnerId <任务标识>`）分配环境，同一环境禁止绕过队列；全忙或存在人工/未知归属游戏时等待（超时记 `DEFERRED`），不要求用户关闭魔兽。
- 自动测试完成、失败或超时后，由本次拥有者经 `Codex-War3-StopTest` 按匹配 `OwnerId` 与 PID/创建时间只清理本次房主并保存日志；严禁结束人工或未知归属进程。
- 以 `result.json`、`cleanup.json`、客户端日志完成标记及断言/OOS 证据验收，不以进程启动或 `FINISHED` 队列状态判通过。
