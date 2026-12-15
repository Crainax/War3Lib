# JASS 转 Zinc 对照与验收

先确认源文件中哪些段由编辑器生成，哪些由项目维护。保留原有 include 保护、版本宏、初始化顺序及对外入口。LH 的 WE 入口约定见项目 README，手写示例可看 `edit/Hero/HeroSelect.j`。

## 同一段逻辑的两种写法

```jass
globals
    integer array points
endglobals
function ResetPoints takes integer count returns nothing
    local integer i = 1
    loop
        exitwhen i > count
        set points[i] = 0
        set i = i + 1
    endloop
endfunction
```

在目标 Zinc library 中保留业务侧需要访问的函数和数组。

```jass
public integer points[];
public function ResetPoints(integer count) {
    integer i;
    for (1 <= i <= count) {
        points[i] = 0;
    }
}
```

## 迁移核对

- 搜索外部调用、宏、字符串注册和生成脚本依赖。对外接口显式 `public`，内部实现保留私有。若旧代码依赖生成后的符号名，检查最终脚本。
- 区分从 0 开始的玩家槽位和从 1 开始的业务编号。验证空范围、首项、末项和退出条件。带副作用的边界、多个 exitwhen 或修改索引的循环要保留原求值顺序。
- 单处 timer 或 trigger 回调可就近匿名化。保留复用的命名函数和注册约定，检查外层变量、嵌套调用、提前返回与资源所有权。
- 长文本改写要区分源码分行和游戏显示换行。保留 `|n`、颜色结束符、转义和拼接空格，按项目现有编译链核对生成字符串。
- 对比迁移前后的公开入口、版本分支、事件注册次数及资源释放。编译结果、游戏行为、多人同步分别记录验证范围。
