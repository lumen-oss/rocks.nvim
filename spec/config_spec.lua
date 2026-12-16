describe("config", function()
    local original_g = vim.g.lux_nvim

    after_each(function()
        vim.g.lux_nvim = original_g
    end)

    describe("config.get", function()
        it("calls a function config", function()
            vim.g.lux_nvim = function()
                return { auto_sync = true, generate_help_pages = false }
            end
            local config = require("lux-nvim.config")
            local result = config.get()
            assert.is_true(result.auto_sync)
            assert.is_false(result.generate_help_pages)
            assert.is_true(result.dynamic_rtp)
        end)
    end)

    describe("config.check", function()
        it("rejects missing fields", function()
            local check = require("lux-nvim.config.check")
            local ok, err = check.validate({})
            assert.is_false(ok)
            assert.is_truthy(err:find("lux: Invalid config.", 1, true))
        end)

        it("reports unrecognized top-level and nested keys", function()
            local check = require("lux-nvim.config.check")
            local keys = check.get_unrecognized_keys({
                lazy = true,
                bogus = 1,
                nested = { x = 1, known = 2 },
                deep = { inner = { extra = 3 } },
            }, {
                lazy = false,
                nested = { known = false },
                deep = { inner = {} },
            })
            assert.is_true(vim.tbl_contains(keys, "bogus"))
            assert.is_true(vim.tbl_contains(keys, "nested.x"))
            assert.is_true(vim.tbl_contains(keys, "deep.inner.extra"))
            assert.is_false(vim.tbl_contains(keys, "lazy"))
            assert.is_false(vim.tbl_contains(keys, "nested.known"))
        end)
    end)
end)
