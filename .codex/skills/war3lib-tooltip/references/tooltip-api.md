# TooltipV2 API 速查

源码：War3Lib `Jass/ui/tooltip/TooltipHub.j`、`TooltipV2.j`、`TooltipV2Grid.j`、`TooltipV2Theme.h`。

## Hub

`begin(integer owner) -> boolean`；`slot(integer index) -> tooltipV2`（0..2，仅begin/commit之间）；`commit()`；`owns(owner) -> boolean`；`hideByOwner(owner)`。

单卡便利入口：`showTitle(owner,text)`、`showText(owner,title,subtitle,body)`、`showCard(owner,icon,title,subtitle,body)`，均返回借用的卡，可接 `setFooter`。修改后由延迟重排自动提交；业务不得自行调用 `commitPrepared`。

## 内容

`layoutText(title,subtitle,body)`、`layoutCard(icon,title,subtitle,body)`、`setSubtitle(text,icon)`、`setFooter(text)`、`addMeta(path,text)`、`clearMeta()`。

`addText(text)`、`addIconLeft(text,path,size)`、`addGrid(columns,size)`、`addSpacer(size)` 返回整数块索引，不返回uiText，不可链式调用旧文字帧方法。追加块按从下向上顺序排列；分段布局位于正文后、footer前。`setText(index,text)`、`setBlockFont(index,size)`、`setBlockColor(index,color)` 操作块。分段布局正文0、标题1、副标题2、footer3，附加块从4开始。

`addGridCell(block,art,caption,owned) -> boolean`：每块最多32格、1..8列；空caption不留文字；owned=false有灰态遮罩。网格帧由V2拥有，不写内部border/ic/text。超过32格分行建多个块，注意追加顺序及总高。

`setWidth(contentWidth)` 固定内容宽；`setNarrowWidth(min,max)` 自适应宽档；`setFontSize(real)` 使用实际字号而非旧整数等级，影响后续块，结构标题/副标题使用主题常量。

## 底层专用

只有独立组件测试或显式拥有生命周期的底层控件才使用 `tooltipV2.create()/destroy()`。`getRoot()` 是稳定布局锚点；`alignToTooltip(point,other,relativePoint,x,y)` 检查目标生命周期/版本，`alignToFrame` 借用外部帧。不得让外部帧先销毁而仍保留锚定。业务联排用Hub，以统一处理owner、原生提示和边界。

`getTextFrame`、分隔线、网格、MetaRow等帧getter只供UNITTEST检查，不作为业务锚点。`isReady`表示当前内容测量/提交完毕；隐藏后待排版内容会取消。低层错误与测量不得影响同步逻辑。
