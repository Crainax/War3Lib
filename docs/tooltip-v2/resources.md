# TooltipV2 外部资源

Git只保存代码、依赖声明与文字说明，不保存本次TooltipV2图片或BLP。

## 打包依赖

`TooltipV2.j` 与 `TooltipV2Skin.j` 使用现有构建器支持的声明格式：

```jass
//# dependency:resource/ui/tooltip-v2/card-top.blp
```

全部10张素材在构建时从 `D:/War3Asset/Import/resource/ui/tooltip-v2/` 读取，入图路径为 `ui\tooltip-v2\文件名.blp`。不需要项目内的assets副本，也无需手工维护Xlimon的imp.ini。该资源根目录由War3Lib `Lua/path.lua` 的path.assets配置，其他机器须准备相同的外部资源或调整资源根配置。

资源文件：divider.blp, icon-frame.blp, icon-cooldown.blp, icon-range.blp, card-top.blp, card-mid.blp, card-bottom.blp, title-left.blp, title-mid.blp, title-right.blp。

## 本机来源与截图

- 原图、BLP来源与生成记录：`D:/War3Asset/Source/tooltip-v2-20261203-133416`。
- 最终17张验收截图：`D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416`。
- 本次迁移逐文件SHA256与提交前保全记录：`D:/War3/Reports/War3Lib/archives/tooltip-v2-commit-20261203-133416`。
- 早期日志/历史截图的完整ZIP见[归档说明](ARCHIVE.md)。所有复制后的文件已逐字节校验，再移除项目内副本。

需要安装到资源根目录时，可显式提供仓外来源：

```powershell
py -X utf8 script/experiments/tooltip_v2/install_assets.py --source D:/War3Asset/Source/tooltip-v2-20261203-133416
```

安装脚本拒绝覆盖内容不同的已有资源。源码声明依赖只负责导入，并不负责从网络下载素材。项目内忽略这两类临时素材目录，防止再次意外提交。

## 项目外资源验证（2026-12-03）

移除仓内素材副本后，War3Lib TooltipV2 UNITTEST/vjassc及打包、Xlimon ALPHA/vjassc和TooltipBusiness打包均通过。两个w3x分别回读10张BLP，与外部依赖资源逐字节一致。构建产物中的临时资源由打包器管理，不作为源码或Git资产提交。

本轮没有重启实机；行为与视觉使用此前验收记录，素材路径变更通过重新打包回读验证。日志保存在上述提交前归档目录，未重新放回docs。
