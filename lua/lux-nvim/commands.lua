local cmd = require("mega.cmdparse")
local config = require("lux-nvim.config.lux-config")
local coro = require("lux-nvim.coroutine")
local log = require("lux-nvim.log")
local lux = require("lux-nvim.lux-lua-shim")
local paths = require("lux-nvim.paths")
local workspace = require("lux-nvim.workspace")

local commands = {}

---@param packages string[]
---@param ws Workspace
---@param cfg Config
local function load_packages(packages, ws, cfg)
    ---@type LuxConfig
    local settings = require("lux-nvim.config").get()

    if settings.dynamic_rtp == false then
        return
    end

    paths.load_packages(packages, ws, cfg)
end

---@param subparser mega.cmdparse.Subparsers
---@param parser_data mega.cmdparse.ParameterParserInputOptions
---@param parameter_data mega.cmdparse.ParameterInputOptions
---@param fn fun(data: unknown)
local function set_up_package_command(subparser, parser_data, parameter_data, fn)
    local parser = subparser:add_parser(parser_data)
    parser:add_parameter(parameter_data)
    parser:set_execute(fn)
end

---@param subparser mega.cmdparse.Subparsers
local function set_up_sync_command(subparser)
    local parser = subparser:add_parser({
        name = "sync",
        help = "Syncs the `lux.toml` state with the filesystem"
    })
    parser:set_execute(function(_)
        local ws = workspace.get():unwrap()
        local cfg = config.default()
        coro.execute(function()
            local report = lux.operations.sync(ws, cfg)
            local added = report and report.added or {}
            local removed = report and report.removed or {}

            load_packages(added, ws, cfg)
            log:info(("synced (%d added, %d removed)"):format(#added, #removed))
        end)
    end)
end

---@param subparser mega.cmdparse.Subparsers
local function set_up_log_command(subparser)
    local parser = subparser:add_parser({
        name = "log",
        help = "Shows the `lux.nvim` logfile for debugging"
    })
    parser:set_execute(require("lux-nvim.operations").open_logfile)
end

---@param subparser mega.cmdparse.Subparsers
local function set_up_edit_command(subparser)
    local parser = subparser:add_parser({
        name = "edit",
        help =
        "Edit the `lux.toml`"
    })
    parser:set_execute(require("lux-nvim.operations").edit)
end

---@param data unknown
---@param pinned boolean
local function set_pinned(data, pinned)
    local ws = workspace.get():unwrap()
    local cfg = config.default()
    local packages = data.namespace.packages

    coro.execute(function()
        local project = ws:single_member_or_select()
        project:set_pinned_state({ regular = packages }, pinned)

        local report = lux.operations.sync(ws, cfg)
        load_packages(report and report.added or {}, ws, cfg)

        log:info(
            ("%s %d package(s)"):format(pinned and "pinned" or "unpinned", #packages)
        )
    end)
end

--- Creates the `:Lux` command
function commands.create_commands()
    local parser = cmd.ParameterParser.new({
        name = "Lux",
        help = "A luxurious package manager for Neovim"
    })
    local subparser = parser:add_subparsers({ name = "commands" })

    set_up_package_command(subparser, {
        name = "update",
        help = "Update plugins managed by Lux"
    }, {
        name = "packages",
        help = "Packages to update",
        nargs = "+",
        required = false,
    }, function(data)
        local ws = workspace.get():unwrap()
        local cfg = config.default()

        coro.execute(function()
            local updated = lux.operations.update(ws, data.namespace.packages, cfg)
            load_packages(updated, ws, cfg)
            log:info(("updated %d package(s)"):format(#(updated or {})))
        end)
    end)

    set_up_package_command(subparser, {
        name = "add",
        help =
        "Installs a set of packages and adds them to `lux.toml`"
    }, {
        name = "packages",
        help = "Packages to install (`package_name` or `package_name@version`)",
        nargs = "+",
    }, function(data)
        local ws = workspace.get():unwrap()
        local cfg = config.default()

        coro.execute(function()
            local added = lux.operations.add(ws, { regular = data.namespace.packages }, cfg)
            load_packages(added, ws, cfg)
            log:info(("installed %d package(s)"):format(#(added or {})))
        end)
    end)

    set_up_package_command(subparser, {
        name = "remove",
        help = "Removes a set of packages from the `lux.toml`"
    }, {
        name = "packages",
        help = "Packages to remove (`package_name`)",
        nargs = "+",
    }, function(data)
        local ws = workspace.get():unwrap()
        local cfg = config.default()

        coro.execute(function()
            local removed = lux.operations.remove(ws, { regular = data.namespace.packages }, cfg)
            local report = lux.operations.sync(ws, cfg)
            load_packages(report and report.added or {}, ws, cfg)
            log:info(("removed %d package(s)"):format(#(removed or {})))
        end)
    end)

    set_up_package_command(subparser, {
        name = "pin",
        help = "Pins a package so that it never gets updated",
    }, {
        name = "packages",
        help = "Packages to pin (`package_name`)",
        nargs = "+",
    }, function(data)
        set_pinned(data, true)
    end)

    set_up_package_command(subparser, {
        name = "unpin",
        help = "Unpins a pinned package so that it can receive updates again",
    }, {
        name = "packages",
        help = "Packages to unpin (`package_name`)",
        nargs = "+",
    }, function(data)
        set_pinned(data, false)
    end)

    set_up_edit_command(subparser)
    set_up_sync_command(subparser)
    set_up_log_command(subparser)

    cmd.create_user_command(parser)
end

return commands
