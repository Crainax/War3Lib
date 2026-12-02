-- 仅限本地域，借用调用方的 TEXT；首次应用字体时校验引擎版本。
local compat = require((...):match('^(.*)%.') .. '.font_compat')

--- 使用完整字体参数设置普通字号，保留引擎当前字号上限。
---@param frame integer # 借用的原生 TEXT
---@param path string # 字体资源路径
---@param size number # 画布逻辑字号
---@return nil # 无返回值
return function(frame, path, size)
    compat.set(frame, path, size)
end
