# 两仓迁移文件清单

> 历史阶段记录（2026-12-03 瘦身重构之前）。当前接口、布局和实测结论以 [瘦身与统一路由验收](refactor-acceptance.md) 为准。

相对当前HEAD；未提交。已跟踪增删与未跟踪新增分别统计，不把所有删行称为冗余。测试入口/构建状态与用户其他修改保持原状。

## War3Lib

分支 `feature/tooltip-v2`；HEAD `2aade2dd7d01851995cdc848066f3189f576e373`。迁移验收时范围内66个文件（本页已排除19个仓外素材条目），已跟踪 +334/-859 行，另有未跟踪文本 2775 行。

| 文件 | 状态 | 增/删或新增文本行 |
|---|---|---|
| [.codex/skills/war3lib-tooltip/SKILL.md](D:/War3/Library/War3Lib/.codex/skills/war3lib-tooltip/SKILL.md) | modified | +24/-71 |
| [.codex/skills/war3lib-tooltip/references/tooltip-api.md](D:/War3/Library/War3Lib/.codex/skills/war3lib-tooltip/references/tooltip-api.md) | modified | +20/-17 |
| [.codex/skills/war3lib-tooltip/references/tooltip-patterns.md](D:/War3/Library/War3Lib/.codex/skills/war3lib-tooltip/references/tooltip-patterns.md) | modified | +16/-26 |
| [Jass/ui/components/image/UIBorder.cfg](D:/War3/Library/War3Lib/Jass/ui/components/image/UIBorder.cfg) | modified | +2/-0 |
| [Jass/ui/composite/UIDialog.cfg](D:/War3/Library/War3Lib/Jass/ui/composite/UIDialog.cfg) | modified | +1/-0 |
| [Jass/ui/composite/UIDialog.j](D:/War3/Library/War3Lib/Jass/ui/composite/UIDialog.j) | modified | +35/-9 |
| [Jass/ui/composite/checkin/SevenDaySign.cfg](D:/War3/Library/War3Lib/Jass/ui/composite/checkin/SevenDaySign.cfg) | modified | +2/-1 |
| [Jass/ui/composite/checkin/SevenDaySign.j](D:/War3/Library/War3Lib/Jass/ui/composite/checkin/SevenDaySign.j) | modified | +33/-36 |
| [Jass/ui/composite/frame/FrameCoordinates.cfg](D:/War3/Library/War3Lib/Jass/ui/composite/frame/FrameCoordinates.cfg) | modified | +2/-0 |
| [Jass/ui/composite/frame/FrameCoordinates.j](D:/War3/Library/War3Lib/Jass/ui/composite/frame/FrameCoordinates.j) | modified | +17/-3 |
| [Jass/ui/composite/hero/HeroSelector.cfg](D:/War3/Library/War3Lib/Jass/ui/composite/hero/HeroSelector.cfg) | modified | +2/-1 |
| [Jass/ui/composite/hero/HeroSelector.j](D:/War3/Library/War3Lib/Jass/ui/composite/hero/HeroSelector.j) | modified | +34/-7 |
| [Jass/ui/composite/loot/LootReveal_Test.j](D:/War3/Library/War3Lib/Jass/ui/composite/loot/LootReveal_Test.j) | modified | +12/-9 |
| [Jass/ui/composite/loot/README.md](D:/War3/Library/War3Lib/Jass/ui/composite/loot/README.md) | modified | +1/-1 |
| [Jass/ui/composite/museum/Museum.cfg](D:/War3/Library/War3Lib/Jass/ui/composite/museum/Museum.cfg) | modified | +2/-1 |
| [Jass/ui/composite/museum/Museum.j](D:/War3/Library/War3Lib/Jass/ui/composite/museum/Museum.j) | modified | +14/-20 |
| [Jass/ui/composite/select/CardSelector.cfg](D:/War3/Library/War3Lib/Jass/ui/composite/select/CardSelector.cfg) | modified | +1/-0 |
| [Jass/ui/composite/select/CardSelector.j](D:/War3/Library/War3Lib/Jass/ui/composite/select/CardSelector.j) | modified | +8/-2 |
| [Jass/ui/composite/select/Selector.cfg](D:/War3/Library/War3Lib/Jass/ui/composite/select/Selector.cfg) | modified | +4/-1 |
| [Jass/ui/composite/select/Selector.j](D:/War3/Library/War3Lib/Jass/ui/composite/select/Selector.j) | modified | +53/-24 |
| `Jass/ui/tooltip/Tooltip.cfg` | deleted | +0/-5 |
| `Jass/ui/tooltip/Tooltip.j` | deleted | +0/-275 |
| [Jass/ui/tooltip/TooltipHub.cfg](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipHub.cfg) | new | 5 |
| [Jass/ui/tooltip/TooltipHub.j](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipHub.j) | new | 247 |
| [Jass/ui/tooltip/TooltipHub.w3a](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipHub.w3a) | new | 二进制 |
| [Jass/ui/tooltip/TooltipHub_Test.j](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipHub_Test.j) | new | 355 |
| [Jass/ui/tooltip/TooltipMetrics_Test.j](D:/War3/Reports/War3Lib/tooltip-v2-refactor-20261203/history/Jass/ui/tooltip/TooltipMetrics_Test.j) | new | 190 |
| `Jass/ui/tooltip/TooltipStack.cfg` | deleted | +0/-1 |
| `Jass/ui/tooltip/TooltipStack.j` | deleted | +0/-80 |
| [Jass/ui/tooltip/TooltipV2.cfg](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipV2.cfg) | new | 8 |
| [Jass/ui/tooltip/TooltipV2.j](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipV2.j) | new | 875 |
| [Jass/ui/tooltip/TooltipV2Grid.cfg](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipV2Grid.cfg) | new | 4 |
| [Jass/ui/tooltip/TooltipV2Grid.j](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipV2Grid.j) | new | 165 |
| [Jass/ui/tooltip/TooltipV2Skin.cfg](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipV2Skin.cfg) | new | 4 |
| [Jass/ui/tooltip/TooltipV2Skin.j](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipV2Skin.j) | new | 78 |
| [Jass/ui/tooltip/TooltipV2Theme.h](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipV2Theme.h) | new | 26 |
| [Jass/ui/tooltip/TooltipV2_Test.j](D:/War3/Library/War3Lib/Jass/ui/tooltip/TooltipV2_Test.j) | new | 382 |
| `Jass/ui/tooltip/Tooltip_Test.j` | deleted | +0/-269 |
| [Jass/utils/ability/SpellUtils.cfg](D:/War3/Library/War3Lib/Jass/utils/ability/SpellUtils.cfg) | modified | +4/-0 |
| [Jass/utils/ability/SpellUtils.j](D:/War3/Library/War3Lib/Jass/utils/ability/SpellUtils.j) | modified | +36/-0 |
| [Lua/tests/tooltip_numbers.lua](D:/War3/Library/War3Lib/Lua/tests/tooltip_numbers.lua) | new | 43 |
| [script/depends/slk/spellutils.lua](D:/War3/Library/War3Lib/script/depends/slk/spellutils.lua) | modified | +11/-0 |
| [script/depends/slk/tooltip_numbers.lua](D:/War3/Library/War3Lib/script/depends/slk/tooltip_numbers.lua) | new | 102 |
| [script/experiments/tooltip_v2/analyze_metrics.py](D:/War3/Library/War3Lib/script/experiments/tooltip_v2/analyze_metrics.py) | new | 43 |
| [script/experiments/tooltip_v2/analyze_real_metrics.py](D:/War3/Library/War3Lib/script/experiments/tooltip_v2/analyze_real_metrics.py) | new | 70 |
| [script/experiments/tooltip_v2/install_assets.py](D:/War3/Library/War3Lib/script/experiments/tooltip_v2/install_assets.py) | new | 21 |
| [script/experiments/tooltip_v2/scan_calls.py](D:/War3/Library/War3Lib/script/experiments/tooltip_v2/scan_calls.py) | new | 90 |

## Xlimon

分支 `feature/tooltip-v2`；HEAD `de1ce4020aaf598d29842aef0ccb391f4c339806`。范围内 93 个文件，已跟踪 +1867/-3512 行，另有未跟踪文本 536 行。

| 文件 | 状态 | 增/删或新增文本行 |
|---|---|---|
| [.codex/skills/xlimon-tooltip/SKILL.md](D:/War3/Maps/Xlimon/.codex/skills/xlimon-tooltip/SKILL.md) | modified | +28/-116 |
| [.codex/skills/xlimon-tooltip/references/tooltip-api.md](D:/War3/Maps/Xlimon/.codex/skills/xlimon-tooltip/references/tooltip-api.md) | modified | +19/-17 |
| [.codex/skills/xlimon-tooltip/references/tooltip-patterns.md](D:/War3/Maps/Xlimon/.codex/skills/xlimon-tooltip/references/tooltip-patterns.md) | modified | +16/-34 |
| [edit/AdvancedShop.j](D:/War3/Maps/Xlimon/edit/AdvancedShop.j) | modified | +22/-31 |
| [edit/Arena.j](D:/War3/Maps/Xlimon/edit/Arena.j) | modified | +25/-52 |
| [edit/DashSystem.j](D:/War3/Maps/Xlimon/edit/DashSystem.j) | modified | +10/-33 |
| [edit/EditTest.j](D:/War3/Maps/Xlimon/edit/EditTest.j) | modified | +39/-53 |
| [edit/GoldSystem.j](D:/War3/Maps/Xlimon/edit/GoldSystem.j) | modified | +8/-37 |
| [edit/Hero.j](D:/War3/Maps/Xlimon/edit/Hero.j) | modified | +3/-10 |
| [edit/HeroSpell.j](D:/War3/Maps/Xlimon/edit/HeroSpell.j) | modified | +2/-7 |
| [edit/MultiPackage.j](D:/War3/Maps/Xlimon/edit/MultiPackage.j) | modified | +1/-1 |
| [edit/UIControl.j](D:/War3/Maps/Xlimon/edit/UIControl.j) | modified | +8/-19 |
| [edit/ability/base/LearnAbility.j](D:/War3/Maps/Xlimon/edit/ability/base/LearnAbility.j) | modified | +42/-97 |
| [edit/ability/intelligent/Intelligent.j](D:/War3/Maps/Xlimon/edit/ability/intelligent/Intelligent.j) | modified | +62/-164 |
| [edit/ability/intelligent/SkinTab.j](D:/War3/Maps/Xlimon/edit/ability/intelligent/SkinTab.j) | modified | +11/-23 |
| [edit/ability/intelligent/TalentFrame.j](D:/War3/Maps/Xlimon/edit/ability/intelligent/TalentFrame.j) | modified | +5/-19 |
| [edit/ability/intelligent/TalentMuseum.j](D:/War3/Maps/Xlimon/edit/ability/intelligent/TalentMuseum.j) | modified | +20/-32 |
| [edit/ability/intelligent/TalentTab.j](D:/War3/Maps/Xlimon/edit/ability/intelligent/TalentTab.j) | modified | +16/-36 |
| [edit/ability/pool/AbilityLock.j](D:/War3/Maps/Xlimon/edit/ability/pool/AbilityLock.j) | modified | +31/-39 |
| [edit/ability/ui/AbilityMuseum.j](D:/War3/Maps/Xlimon/edit/ability/ui/AbilityMuseum.j) | modified | +13/-15 |
| [edit/dungeon/MopUp.j](D:/War3/Maps/Xlimon/edit/dungeon/MopUp.j) | modified | +28/-26 |
| [edit/dungeon/MopUpEntry.j](D:/War3/Maps/Xlimon/edit/dungeon/MopUpEntry.j) | modified | +7/-18 |
| [edit/game/UIDifficulty.j](D:/War3/Maps/Xlimon/edit/game/UIDifficulty.j) | modified | +21/-31 |
| [edit/hero/BayunziBorrow.j](D:/War3/Maps/Xlimon/edit/hero/BayunziBorrow.j) | modified | +3/-11 |
| [edit/hero/Dadi.j](D:/War3/Maps/Xlimon/edit/hero/Dadi.j) | modified | +11/-24 |
| [edit/hero/HeroSelectorBridge.j](D:/War3/Maps/Xlimon/edit/hero/HeroSelectorBridge.j) | modified | +28/-38 |
| [edit/hero/KongmingMirror.j](D:/War3/Maps/Xlimon/edit/hero/KongmingMirror.j) | modified | +12/-11 |
| [edit/hero/TianjinfengRelic.j](D:/War3/Maps/Xlimon/edit/hero/TianjinfengRelic.j) | modified | +4/-11 |
| [edit/hero/Tianzi.j](D:/War3/Maps/Xlimon/edit/hero/Tianzi.j) | modified | +15/-28 |
| [edit/hero/Xiaomai.j](D:/War3/Maps/Xlimon/edit/hero/Xiaomai.j) | modified | +35/-55 |
| [edit/hero/intimacy/IntimacyGrowthActions.j](D:/War3/Maps/Xlimon/edit/hero/intimacy/IntimacyGrowthActions.j) | modified | +4/-5 |
| [edit/hero/intimacy/IntimacyGrowthUI.j](D:/War3/Maps/Xlimon/edit/hero/intimacy/IntimacyGrowthUI.j) | modified | +17/-16 |
| [edit/hero/intimacy/IntimacyMuseum.j](D:/War3/Maps/Xlimon/edit/hero/intimacy/IntimacyMuseum.j) | modified | +44/-49 |
| [edit/hero/intimacy/ResonanceUI.j](D:/War3/Maps/Xlimon/edit/hero/intimacy/ResonanceUI.j) | modified | +32/-30 |
| [edit/hero/skin/HeroSkinMuseum.j](D:/War3/Maps/Xlimon/edit/hero/skin/HeroSkinMuseum.j) | modified | +23/-47 |
| [edit/item/BloodGemSelection.j](D:/War3/Maps/Xlimon/edit/item/BloodGemSelection.j) | modified | +2/-6 |
| [edit/item/DirectionalCompass.j](D:/War3/Maps/Xlimon/edit/item/DirectionalCompass.j) | modified | +11/-21 |
| [edit/item/EquitTool.j](D:/War3/Maps/Xlimon/edit/item/EquitTool.j) | modified | +50/-70 |
| [edit/item/Equitment.j](D:/War3/Maps/Xlimon/edit/item/Equitment.j) | modified | +48/-177 |
| [edit/item/ItemReplace.j](D:/War3/Maps/Xlimon/edit/item/ItemReplace.j) | modified | +9/-11 |
| [edit/item/Shengjingshi.j](D:/War3/Maps/Xlimon/edit/item/Shengjingshi.j) | modified | +7/-8 |
| [edit/item/SuperShopResonanceMirror.j](D:/War3/Maps/Xlimon/edit/item/SuperShopResonanceMirror.j) | modified | +3/-8 |
| [edit/item/implement/SetMuseum.j](D:/War3/Maps/Xlimon/edit/item/implement/SetMuseum.j) | modified | +15/-21 |
| [edit/item/implement/SetTool.j](D:/War3/Maps/Xlimon/edit/item/implement/SetTool.j) | modified | +36/-164 |
| [edit/item/implement/SetUI.j](D:/War3/Maps/Xlimon/edit/item/implement/SetUI.j) | modified | +26/-35 |
| [edit/item/ui/CombineOption.j](D:/War3/Maps/Xlimon/edit/item/ui/CombineOption.j) | modified | +47/-116 |
| [edit/item/ui/ItemMuseum.j](D:/War3/Maps/Xlimon/edit/item/ui/ItemMuseum.j) | modified | +45/-33 |
| [edit/item/ui/ItemReplaceMuseum.j](D:/War3/Maps/Xlimon/edit/item/ui/ItemReplaceMuseum.j) | modified | +28/-25 |
| [edit/item/ui/MythChances.j](D:/War3/Maps/Xlimon/edit/item/ui/MythChances.j) | modified | +24/-56 |
| [edit/item/ui/WishMuseum.j](D:/War3/Maps/Xlimon/edit/item/ui/WishMuseum.j) | modified | +28/-67 |
| [edit/item/ui/YDDMuseum.j](D:/War3/Maps/Xlimon/edit/item/ui/YDDMuseum.j) | modified | +11/-33 |
| [edit/item/ui/YDDMuseum_Test.j](D:/War3/Maps/Xlimon/edit/item/ui/YDDMuseum_Test.j) | modified | +3/-45 |
| [edit/shop/ItemShop.j](D:/War3/Maps/Xlimon/edit/shop/ItemShop.j) | modified | +25/-35 |
| [edit/shop/KeyShop.j](D:/War3/Maps/Xlimon/edit/shop/KeyShop.j) | modified | +31/-92 |
| [edit/shop/PortalShop.j](D:/War3/Maps/Xlimon/edit/shop/PortalShop.j) | modified | +22/-42 |
| [edit/shop/SpellShop.j](D:/War3/Maps/Xlimon/edit/shop/SpellShop.j) | modified | +54/-69 |
| [edit/shop/mall/MallMuseum.j](D:/War3/Maps/Xlimon/edit/shop/mall/MallMuseum.j) | modified | +9/-17 |
| [edit/shop/season/SeasonBuffUI.j](D:/War3/Maps/Xlimon/edit/shop/season/SeasonBuffUI.j) | modified | +25/-40 |
| [edit/shop/season/SeasonShopUI.j](D:/War3/Maps/Xlimon/edit/shop/season/SeasonShopUI.j) | modified | +46/-56 |
| [edit/shop/super/SuperShop.j](D:/War3/Maps/Xlimon/edit/shop/super/SuperShop.j) | modified | +36/-93 |
| [edit/shop/super/SuperShopEquipment.j](D:/War3/Maps/Xlimon/edit/shop/super/SuperShopEquipment.j) | modified | +9/-16 |
| [edit/shop/super/SuperShopMuseum.j](D:/War3/Maps/Xlimon/edit/shop/super/SuperShopMuseum.j) | modified | +9/-22 |
| [edit/shop/super/SuperShopOriginPrism.j](D:/War3/Maps/Xlimon/edit/shop/super/SuperShopOriginPrism.j) | modified | +11/-16 |
| [edit/shop/super/SuperShopTalent.j](D:/War3/Maps/Xlimon/edit/shop/super/SuperShopTalent.j) | modified | +4/-12 |
| [edit/shop/super/SuperShopTalentBook.j](D:/War3/Maps/Xlimon/edit/shop/super/SuperShopTalentBook.j) | modified | +10/-11 |
| [edit/shop/super/SuperShopUltimateStone.j](D:/War3/Maps/Xlimon/edit/shop/super/SuperShopUltimateStone.j) | modified | +4/-10 |
| [edit/system/achieve/AchiUpMuseum.j](D:/War3/Maps/Xlimon/edit/system/achieve/AchiUpMuseum.j) | modified | +31/-33 |
| [edit/system/achieve/AchieveMuseum.j](D:/War3/Maps/Xlimon/edit/system/achieve/AchieveMuseum.j) | modified | +12/-18 |
| [edit/system/level/LevelMuseum.j](D:/War3/Maps/Xlimon/edit/system/level/LevelMuseum.j) | modified | +19/-21 |
| [edit/ui/AbilityTool.j](D:/War3/Maps/Xlimon/edit/ui/AbilityTool.j) | modified | +118/-202 |
| [edit/ui/AbilityTool_Test.j](D:/War3/Maps/Xlimon/edit/ui/AbilityTool_Test.j) | modified | +27/-39 |
| [edit/ui/AuraUI.j](D:/War3/Maps/Xlimon/edit/ui/AuraUI.j) | modified | +8/-14 |
| [edit/ui/AutoSpellUI.j](D:/War3/Maps/Xlimon/edit/ui/AutoSpellUI.j) | modified | +20/-19 |
| [edit/ui/CenterUp.j](D:/War3/Maps/Xlimon/edit/ui/CenterUp.j) | modified | +6/-19 |
| [edit/ui/DamageCompositionPet.j](D:/War3/Maps/Xlimon/edit/ui/DamageCompositionPet.j) | modified | +3/-5 |
| [edit/ui/FiveChoice.j](D:/War3/Maps/Xlimon/edit/ui/FiveChoice.j) | modified | +7/-4 |
| [edit/ui/SettingFrame.j](D:/War3/Maps/Xlimon/edit/ui/SettingFrame.j) | modified | +5/-23 |
| [edit/ui/TabUI.j](D:/War3/Maps/Xlimon/edit/ui/TabUI.j) | modified | +68/-74 |
| [edit/ui/TooltipBusiness_Test.j](D:/War3/Maps/Xlimon/edit/ui/TooltipBusiness_Test.j) | new | 206 |
| [edit/ui/TooltipCommandPairs_Test.j](D:/War3/Maps/Xlimon/edit/ui/TooltipCommandPairs_Test.j) | new | 96 |
| [edit/ui/TooltipNativeHover_Test.j](D:/War3/Maps/Xlimon/edit/ui/TooltipNativeHover_Test.j) | new | 78 |
| [edit/ui/TooltipPanels_Test.j](D:/War3/Maps/Xlimon/edit/ui/TooltipPanels_Test.j) | new | 156 |
| [edit/ui/arena/ArenaMonsterBanUI.j](D:/War3/Maps/Xlimon/edit/ui/arena/ArenaMonsterBanUI.j) | modified | +7/-19 |
| [edit/ui/monster/MonsterStopOption.j](D:/War3/Maps/Xlimon/edit/ui/monster/MonsterStopOption.j) | modified | +6/-24 |
| [edit/ui/setting/SettingBaseUI.j](D:/War3/Maps/Xlimon/edit/ui/setting/SettingBaseUI.j) | modified | +21/-30 |
| [edit/unit/Attr.j](D:/War3/Maps/Xlimon/edit/unit/Attr.j) | modified | +58/-112 |
| [edit/unit/Moshou.j](D:/War3/Maps/Xlimon/edit/unit/Moshou.j) | modified | +18/-46 |
| [edit/unit/pet/Pet.j](D:/War3/Maps/Xlimon/edit/unit/pet/Pet.j) | modified | +16/-19 |
| [edit/unit/pet/PetArchiveSkill.j](D:/War3/Maps/Xlimon/edit/unit/pet/PetArchiveSkill.j) | modified | +5/-18 |
| [edit/unit/pet/PetCombine.j](D:/War3/Maps/Xlimon/edit/unit/pet/PetCombine.j) | modified | +27/-56 |
| [edit/unit/pet/PetMuseum.j](D:/War3/Maps/Xlimon/edit/unit/pet/PetMuseum.j) | modified | +23/-28 |
| [edit/unit/pet/PetSkin.j](D:/War3/Maps/Xlimon/edit/unit/pet/PetSkin.j) | modified | +4/-11 |
| [edit/unit/pet/PetUI.j](D:/War3/Maps/Xlimon/edit/unit/pet/PetUI.j) | modified | +5/-16 |

这是2026-12-03迁移收尾时的源码/技能/资产清单，不包含本次文档整理。逐文件SHA256、范围外保全记录和资产比对结果见[仓外归档](ARCHIVE.md)中的completion-audit-20261203。

本页为迁移验收快照，不是Git最终提交清单；图片与BLP已移出项目，不包含在提交中，详见[资源说明](resources.md)。
