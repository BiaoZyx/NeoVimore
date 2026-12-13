-- ============================================================
-- SPC F 文件查找
-- 优先用 fzf（内嵌终端，输入/高亮/速度都最好）；
-- 没装 fzf 或显式关闭时退回内置模糊查找。
-- ============================================================
local M = {}

local api = vim.api
local fn = vim.fn
local ns = api.nvim_create_namespace('vimore.finder')

local state = {
    active = false,
    win = nil,
    buf = nil,
    files = {},
    matches = {},
    query = '',
    selected = 1,
}

local function close()
    state.active = false
    if state.win and api.nvim_win_is_valid(state.win) then api.nvim_win_close(state.win, true) end
    state.win, state.buf = nil, nil
end

local function collect()
    if fn.executable('git') == 1 then
        local root = vim.fs.root(0, { '.git' })
        if root then
            local ok, out = pcall(fn.systemlist, { 'git', '-C', root, 'ls-files' })
            if ok and vim.v.shell_error == 0 and #out > 0 then return out end
        end
    end
    -- 不在 git 仓库时只列当前目录：家目录里递归 glob 会扫十万文件，
    -- 慢到几十秒；要找项目里的文件请先 :cd 到项目根。
    local files = {}
    for _, f in ipairs(fn.glob('*', true, true)) do
        if not f:match('/.git$') and not f:match('/node_modules$') then
            table.insert(files, fn.isdirectory(f) == 1 and (f .. '/') or f)
        end
    end
    table.sort(files)
    return files
end

local function use_fzf() return fn.executable('fzf') == 1 and vim.g.vimore_use_fzf ~= false end

local function fzf()
    local files = collect()
    local input, output = fn.tempname(), fn.tempname()
    fn.writefile(files, input)
    local cmd = 'fzf --reverse < ' .. fn.shellescape(input) .. ' > ' .. fn.shellescape(output)

    local buf = api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = 'wipe'
    local width = math.min(120, vim.o.columns - 4)
    local height = math.min(24, vim.o.lines - 6)
    local win = api.nvim_open_win(buf, true, {
        relative = 'editor',
        row = math.floor((vim.o.lines - height) / 2),
        col = math.floor((vim.o.columns - width) / 2),
        width = width,
        height = height,
        style = 'minimal',
        border = 'rounded',
        title = ' fzf ',
    })

    local function cleanup()
        if api.nvim_win_is_valid(win) then pcall(api.nvim_win_close, win, true) end
        pcall(fn.delete, input)
        pcall(fn.delete, output)
    end

    pcall(fn.termopen, { '/bin/sh', '-c', cmd }, {
        on_exit = function()
            local choices = fn.filereadable(output) == 1 and fn.readfile(output) or {}
            local file = choices[1]
            vim.schedule(function()
                cleanup()
                if file and file ~= '' then pcall(vim.cmd.edit, fn.fnameescape(file)) end
            end)
        end,
    })
    vim.cmd.startinsert()
end

-- ---------- 内置回退 ----------
local function fuzzy(query, text)
    if query == '' then return true end
    local qi = 1
    for i = 1, #text do
        if text:sub(i, i):lower() == query:sub(qi, qi):lower() then
            qi = qi + 1
            if qi > #query then return true end
        end
    end
    return false
end

local BS = api.nvim_replace_termcodes('<BS>', true, false, true)
local CR = api.nvim_replace_termcodes('<CR>', true, false, true)
local ESC = api.nvim_replace_termcodes('<Esc>', true, false, true)
local CU = api.nvim_replace_termcodes('<C-u>', true, false, true)
local CN = api.nvim_replace_termcodes('<C-n>', true, false, true)
local CP = api.nvim_replace_termcodes('<C-p>', true, false, true)

local function draw()
    if not state.buf or not api.nvim_buf_is_valid(state.buf) then return end
    state.matches = {}
    for _, f in ipairs(state.files) do
        if fuzzy(state.query, f) then table.insert(state.matches, f) end
        if #state.matches >= 300 then break end
    end
    if state.selected > math.max(1, #state.matches) then state.selected = 1 end

    local lines = { '> ' .. state.query .. '  (' .. #state.matches .. ' files)' }
    for i, f in ipairs(state.matches) do
        table.insert(lines, (i == state.selected and '* ' or '  ') .. f)
    end
    api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
    api.nvim_buf_set_option(state.buf, 'modifiable', true)
    api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
    api.nvim_buf_set_option(state.buf, 'modifiable', false)

    if #state.matches > 0 then
        local row = state.selected
        api.nvim_buf_add_highlight(state.buf, ns, 'Visual', row, 0, -1)
        -- 给命中的字符上色
        local text = state.matches[state.selected]
        local qi = 1
        for i = 1, #text do
            if text:sub(i, i):lower() == state.query:sub(qi, qi):lower() then
                api.nvim_buf_add_highlight(state.buf, ns, 'Search', row, i - 1, i)
                qi = qi + 1
                if qi > #state.query then break end
            end
        end
    end
end

local function builtin()
    state.files = collect()
    state.query = ''
    state.selected = 1

    local buf = api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = 'wipe'
    vim.bo[buf].filetype = 'vimore-finder'
    local width = math.min(100, vim.o.columns - 4)
    local height = math.min(20, vim.o.lines - 6)
    state.win = api.nvim_open_win(buf, true, {
        relative = 'editor',
        row = math.floor((vim.o.lines - height) / 2),
        col = math.floor((vim.o.columns - width) / 2),
        width = width,
        height = height,
        style = 'minimal',
        border = 'rounded',
        title = ' Find file ',
    })
    state.buf = buf
    state.active = true
    draw()
end

local function handle(key)
    if not state.active then return nil end
    if key == ESC then
        close()
    elseif key == CR then
        local file = state.matches[state.selected]
        close()
        if file then pcall(vim.cmd.edit, fn.fnameescape(file)) end
    elseif key == BS or key == '\127' or key == '\8' then
        state.query = state.query:sub(1, -2)
        state.selected = 1
        draw()
    elseif key == CU then
        state.query = ''
        state.selected = 1
        draw()
    elseif key == CN or key == CP then
        local d = key == CN and 1 or -1
        state.selected = math.max(1, math.min(math.max(1, #state.matches), state.selected + d))
        draw()
    elseif #key == 1 and key:match('[%w%.%-%_/]') then
        state.query = state.query .. key
        state.selected = 1
        draw()
    end
    return ''
end

vim.on_key(function(key) return handle(key) end, ns)

function M.find_files()
    if state.active then
        close()
        return
    end
    if use_fzf() then
        fzf()
    else
        builtin()
    end
end

return M
