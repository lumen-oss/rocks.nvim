local M = {}

function M.snapshot(names)
    local snap = {}
    for _, name in ipairs(names) do
        snap[name] = package.loaded[name]
    end
    return snap
end

function M.restore(snap)
    for name, value in pairs(snap) do
        package.loaded[name] = value
    end
end

function M.stub(name, value)
    package.loaded[name] = value
end

function M.unload(name)
    package.loaded[name] = nil
end

function M.tempdir()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir, "p")
    return dir
end

function M.rm(path)
    if path then
        vim.fn.delete(path, "rf")
    end
end

return M
