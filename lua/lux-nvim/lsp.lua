local lsp = {}

local pathlib = require("pathlib") ---@as PathlibPath

local port_path = pathlib.stdpath("run") / "lux-lsp-port"

function lsp.configure_lsp()
    local cfg = require("lux-nvim.config.lux-config").default()
    local lsp_bin = vim.fn.stdpath("data") .. "/lux/jit/bin/lx-lsp"

    local ws = require("lux-nvim.workspace").get_unchecked()
    if ws then
        local tree_ok, tree = pcall(ws.tree, ws, cfg)
        if tree_ok and tree then
            local candidate = tree:bin() .. "/lx-lsp"
            if vim.fn.executable(candidate) == 1 then
                lsp_bin = candidate
            end
        end
    end

    vim.lsp.config("lx-lsp", {
        cmd = { lsp_bin },
        root_dir = function(_, on_dir)
            on_dir(vim.fn.stdpath("config"))
        end,
        cmd_env = {
            LUX_LSP_PORT_FILE = port_path:tostring(),
        }
    })

    vim.lsp.enable("lx-lsp")
end

function lsp.configure_progress()
    vim.env.LUX_LSP_PORT_FILE = port_path:tostring()

    local ws = require("lux-nvim.workspace").get_unchecked()
    if not ws then
        return
    end

    port_path:register_watcher("lux_connect_to_lsp", function()
        require("lux-nvim.lux-lua-shim").progress.set_connection(ws)

        port_path:unregister_watcher("lux_connect_to_lsp")
    end)
end

return lsp
