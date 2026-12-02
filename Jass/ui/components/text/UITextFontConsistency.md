# 字体设置一致性对照

入口为 `UITextFontConsistency_Test.j`；VERSION_UNITTEST / vjassc / ydlua 打包，用例取消 Lua 启动。

首次准备资源：

```powershell
Copy-Item Jass/ui/components/text/FontConsistency.fdf,Jass/ui/components/text/FontConsistency.toc UnitTestMap/map/ui/
Copy-Item ../LuaLib/lib/ui/innerjapi/adaptive/assets/YaHeiBold.ttf UnitTestMap/map/Fonts/FontConsistency.ttf
```

临时选择本用例后编译，结束恢复原 `Jass/config/UnitTest.h`。自动测试走共享 A/B 队列，
`ClientLogDirectory=War3Lib/logs`，完成正则 `\[UT_DONE\] dz_font_consistency`。
单端日志 78 个断言：两个字号、三轮 FDF/DZ flags=0/flags=1/scoped unlock，
flags=0 与 FDF 使用同一个字体对象和 ppem；大字校验默认32、解锁后69/72/75。
字体对象地址仅在同一进程内比较，不比较跨进程地址。
`DzFrameGetWidth` 不是本测试需要的文本内在宽度，因此不拿其数值证明字宽一致。
JASS 请求使用 `9.9 / 1300.0` 避免超长小数字面量在游戏中的解析偏差。

2026-12-02：双端 D3D8、单端 OpenGL 通过，最终截图通过，归属清理成功。
本地 DZ flags=0 没有复现 InnerJAPI 1.49-9 原字体封装的漏参问题。
完整根因、原始日志及指令证据位于相邻 LuaLib：
`docs/research/font-setter-consistency/README.md`。
最终截图：
`D:/War3/Reports/War3Lib/UI截图/font-setter-consistency/20261202-224223-A-8f2463.jpg`。
