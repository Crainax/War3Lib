# 核实交付种类、固定路径与文件名

## Scope

Use this for Xlimon skill/item/unit command button icons. The normal output is a bright `BTN*.blp`; create and install `DISBTN*.blp` only when the user explicitly asks for a disabled/dark icon or the object editor field needs one.

Use the native War3Lib icon framing script directly. Do not write a new PNG-to-BLP conversion script after icon art is generated. Edit only the config area in `D:\War3\Library\War3Lib\Lua\image\1.批量图标加框.lua`, especially `paths.icon_base_dir` and generation flags, then run that script once to produce framed PNG previews and BLP files.

## Fixed Paths

- Source PNG workspace: `D:\War3Asset\Asset\Xlimon\Icon\<yyyyMMdd>\`
- Icon framing script: `D:\War3\Library\War3Lib\Lua\image\1.批量图标加框.lua`
- Bright map icons: `D:\War3\Maps\Xlimon\OriginMap\resource\replaceabletextures\commandbuttons\`
- Disabled map icons: `D:\War3\Maps\Xlimon\OriginMap\resource\replaceabletextures\commandbuttonsdisabled\`
- Object editor reference:
  - Bright: `ReplaceableTextures\\CommandButtons\\BTN<Name>.blp`
  - Disabled: `ReplaceableTextures\\CommandButtonsDisabled\\DISBTN<Name>.blp`
