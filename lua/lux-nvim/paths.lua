-- Module for symlinking the tree's site/pack/lux directory and loading packages
-- into the current Neovim session.

local Path = require("pathlib")

local paths = {}

local workspace = require("lux-nvim.workspace")
local config = require("lux-nvim.config.lux-config")
local log = require("lux-nvim.log")

---@type table<string, boolean>
local sourced = {}

local function generate_help_tags_for_package(pkg, tree)
    local target = Path(tree:root()) / "site/pack/lux" / (pkg:opt() and "opt" or "start") / pkg:name()

    vim.cmd.helptags({
        args = { tostring(target / "doc") },
        mods = { silent = true },
    })
end

---@param target string
function paths.source_plugin_files(target)
    if sourced[target] then
        return
    end

    sourced[target] = true

    local rtp = require("rtp_nvim")

    local source_ok, err = pcall(rtp.source_rtp_dir, target)
    if not source_ok then
        log:warning("unable to source " .. target .. ": " .. tostring(err))
        return
    end

    source_ok, err = pcall(rtp.source_after_plugin_dir, target)
    if not source_ok then
        log:warning("unable to source after/plugin in " .. target .. ": " .. tostring(err))
    end
end

--- Load a package into the 'runtimepath'.
---@param packages LockedPackage[]
---@param ws Workspace
---@param cfg Config
function paths.load_packages(packages, ws, cfg)
    local tree = ws:tree(cfg)

    for _, pkg in ipairs(packages) do
        local target = Path(tree:root()) / "site/pack/lux" / (pkg:opt() and "opt" or "start") / pkg:name()

        if target:is_dir() then
            vim.opt.runtimepath:append(tostring(target))

            if not pkg:opt() then
                paths.source_plugin_files(tostring(target))
            end
        end
    end

    paths.generate_help_tags(packages, ws, cfg)
end

--- Generate help tags for installed packages.
---@param packages LockedPackage[]?
---@param ws Workspace
---@param cfg Config
function paths.generate_help_tags(packages, ws, cfg)
    if cfg.generate_help_pages == false then
        return
    end

    local tree = ws:tree(cfg)

    if not packages then
        local lockfile = tree:lockfile()

        packages = vim.iter(pairs(lockfile:rocks()))
            :map(function(_, pkg)
                return pkg
            end)
            :totable()
    end

    for _, pkg in ipairs(packages) do
        generate_help_tags_for_package(pkg, tree)
    end
end

--- Ensures that the symlink between the site/pack/lux directory from the tree and the
--- actual Neovim site is maintained properly.
function paths.ensure_symlink()
    local cfg = config.default()
    local ws = workspace.get_unchecked()

    if not ws then
        return
    end

    local tree_ok, tree = pcall(ws.tree, ws, cfg)
    if not tree_ok or not tree then
        return
    end

    local source = Path(tree:root()) / "site/pack/lux"
    if not source:is_dir() then
        return
    end

    local target = Path.stdpath("data") / "site/pack/lux"
    local parent = target:parent_assert()
    if not parent:is_dir() then
        if not parent:mkdir(Path.permission("rwxr-xr-x"), true) then
            log:fatal("unable to create " .. tostring(parent))
            return
        end
    end

    -- HACK(vhyrro): pathlib incorrectly dispatches to `stat` instead of `lstat`, so we
    -- need to manually use `vim.uv` here.
    local stat = vim.uv.fs_lstat(tostring(target))

    if stat then
        if stat.type ~= "link" then
            log:fatal(tostring(target) .. " is not a symlink - move it to a different location and restart Neovim")
            return
        end

        local current = vim.uv.fs_readlink(tostring(target))
        if current and Path(current) == source then
            return
        end

        local unlink_ok, unlink_err = target:unlink()
        if not unlink_ok then
            log:fatal("unable to remove old symlink " .. tostring(target) .. ": " .. tostring(unlink_err))
            return
        end
    end

    local link_ok, link_err = source:symlink_to(target)

    if not link_ok then
        log:fatal(
            "unable to create symlink " .. tostring(target) .. " -> " .. tostring(source) .. ": " .. tostring(link_err)
        )
    end
end

return paths
