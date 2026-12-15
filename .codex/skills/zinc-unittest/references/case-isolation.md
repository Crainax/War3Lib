# Zinc 测试分支与状态隔离

## 以时间、商城权限或存档读取为例

优先使用现成测试入口或向纯逻辑传入测试值。确需在业务代码中替换外部读取时，保留真实路径。测试分支、变量、设置入口及 onInit 注册使用一致的版本和平台保护。沿用项目已有的更窄条件，例如 LH 的 `edit/system/Continous.j` 对平台与版本同时筛选。

```jass
#if (CURRENT_BUILD_VERSION != VERSION_RELEASE)
private boolean passOverrideEnabled = false;
private boolean passOverrideValue = false;
#endif

private function HasPass(player p) -> boolean {
    #if (CURRENT_BUILD_VERSION != VERSION_RELEASE)
    if (passOverrideEnabled) {
        return passOverrideValue;
    }
    #endif
    return mallItem.hasByPlayer(p, "PASS1");
}
```

示例仅适用于已有该商城接口的模块。启用标志和模拟值分离，区分“强制为假”和“关闭覆盖”。默认保持关闭。测试不得写真实存档、消费真实权益或修改人工环境。

## 设计与恢复

1. 正常路径核对初始状态和一次操作的结果。边界覆盖阈值前、恰好达到、超过阈值。异常覆盖未就绪、读取失败或无效数据。权限分别覆盖有、无和关闭覆盖后的真实分支。
2. 每例先保存原开关、模拟值和会改变的业务状态。设置模拟值后启用开关，调用被测入口并保存实际结果。将操作封装成可返回的内部函数，外层负责清理，避免内部早退跳过恢复。
3. 在可能终止流程的断言之前恢复现场。先关闭覆盖、还原旧值，再恢复原开关。嵌套用例恢复上一层，不能一律清零。释放本例创建的对象，撤销本例注册。
4. 延时用例在最后一个回调完成后恢复。超时或取消时也要停止后续写入并走一次清理。不同用例共享覆盖变量时串行运行。`UnitTestAutoTimer` 的结束回调按时间触发，不能证明业务回调已经完成。
5. 断言同时检查结果和恢复后的状态。再按相反顺序执行有权限与无权限用例，确保互不污染。日志包含模块、场景、期望与实际值。完成标记放在全部断言和清理之后。

用静态检查确认测试代码不会进入正式分支。仅在任务允许对应构建时核对正式产物，不为检查宏自行更改发布模式。
