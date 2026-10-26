local config = {}

---@tag vim.g.lux_nvim
---@tag g:lux_nvim
---@class LuxConfig
---
--- Whether to query luarocks.org lazily (Default: `false`).
--- Setting this to `true` may improve startup time,
--- but features like auto-completion will lag initially.
---@field lazy? boolean
---
--- Whether to automatically add freshly installed plugins to the 'runtimepath'.
--- (Default: `true` for the best default experience).
---@field dynamic_rtp? boolean
---
--- Whether to re-generate plugins help pages after installation/upgrade. (Default: `true`).
---@field generate_help_pages? boolean
---
--- Whether to auto-sync if plugins cannot be found on startup. (Default: `false`).
--- If unset, lux.nvim will prompt to sync.
---@field auto_sync? boolean

---@type LuxConfig | fun():LuxConfig
vim.g.lux_nvim = vim.g.lux_nvim

local defaults = {
    lazy = false,
    dynamic_rtp = true,
    generate_help_pages = true,
    auto_sync = false,
}

---@return LuxConfig
function config.get()
    local user_config = vim.g.lux_nvim

    if type(user_config) == "function" then
        user_config = user_config()
    end

    if type(user_config) ~= "table" then
        user_config = {}
    end

    return vim.tbl_deep_extend("force", defaults, user_config)
end

return config
