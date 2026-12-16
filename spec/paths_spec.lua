local helpers = dofile("spec/helpers.lua")
local Path = require("pathlib")

describe("paths", function()
    local snap
    local orig_rtp
    local root
    local ws
    local tree
    local start_pkg
    local opt_pkg
    local sourced_calls
    local paths

    local function pkg(name, opt)
        return {
            name = function() return name end,
            opt = function() return opt end,
        }
    end

    before_each(function()
        snap = helpers.snapshot({
            "lux-nvim.paths",
            "lux-nvim.workspace",
            "lux-nvim.config.lux-config",
            "lux-nvim.config",
            "lux-nvim.log",
            "rtp_nvim",
        })
        orig_rtp = vim.opt.runtimepath:get()
        root = helpers.tempdir()
        sourced_calls = {}
        start_pkg = pkg("pkg", false)
        opt_pkg = pkg("optpkg", true)
        tree = { root = function() return root end }
        ws = { tree = function() return tree end }
        helpers.stub("lux-nvim.workspace", {})
        helpers.stub("lux-nvim.config.lux-config", {})
        helpers.stub("lux-nvim.config", {
            get = function() return { generate_help_pages = true } end,
        })
        helpers.stub("lux-nvim.log", {})
        helpers.stub("rtp_nvim", {
            source_rtp_dir = function(target)
                table.insert(sourced_calls, { kind = "rtp", target = target })
            end,
            source_after_plugin_dir = function(target)
                table.insert(sourced_calls, { kind = "after", target = target })
            end,
        })
        helpers.unload("lux-nvim.paths")
        paths = require("lux-nvim.paths")
    end)

    after_each(function()
        vim.o.runtimepath = table.concat(orig_rtp, ",")
        helpers.restore(snap)
        helpers.rm(root)
    end)

    local function setup_layout(name, opt, help_text)
        local dir = Path(root) / "site/pack/lux" / (opt and "opt" or "start") / name
        vim.fn.mkdir(tostring(dir / "doc"), "p")
        vim.fn.writefile({ help_text }, tostring(dir / "doc" / "help.txt"))
        return dir
    end

    it("load_packages appends rtp, sources only start, generates tags", function()
        local start_dir = setup_layout("pkg", false, "*pkg.txt*")
        local opt_dir = setup_layout("optpkg", true, "*optpkg.txt*")

        paths.load_packages({ start_pkg, opt_pkg }, ws, { marker = true })

        local rtp = table.concat(vim.opt.runtimepath:get(), "\n")
        assert.truthy(rtp:find(tostring(start_dir), 1, true))
        assert.truthy(rtp:find(tostring(opt_dir), 1, true))
        assert.equals(2, #sourced_calls)
        assert.equals(tostring(start_dir), sourced_calls[1].target)
        assert.equals("rtp", sourced_calls[1].kind)
        assert.equals("after", sourced_calls[2].kind)
        assert.equals("file", vim.fn.filereadable(tostring(start_dir / "doc" / "tags")) == 1 and "file" or "missing")
        assert.equals("file", vim.fn.filereadable(tostring(opt_dir / "doc" / "tags")) == 1 and "file" or "missing")
    end)
end)
