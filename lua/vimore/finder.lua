-- ============================================================
-- 轻量模糊文件查找：SPC F
-- 不依赖 telescope/fzf；用内置浮动窗口 + 子序列匹配。
-- ============================================================
local M = {}

local api = vim.api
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

local function collect()
    local files = {}
    for _, f in ipairs(vim.fn.glob('**/*', true, true)) do
        if vim.fn.isdirectory(f) == 0 and not f:match('/.git/') and not f:match('/node_modules/') then
            table.insert(files, f)
        end
    end
    table.sort(files)
    return files
end

local function draw()
    if not state.buf or not api.nvim_buf_is_valid(state.buf) then return end
    state.matches = {}
    for _, f in ipairs(state.files) do
        if fuzzy(state.query, f) then table.insert(state.matches, f) end
        if #state.matches >= 200 then break end
    end
    if state.selected > math.max(1, #state.matches) then state.selected = 1 end

    local lines = { '> ' .. state.query .. '  (' .. #state.matches .. ' files)' }
    for i, f in ipairs(state.matches) do
        table.insert(lines, (i == state.selected and '* ' or '  ') .. f)
    end
    api.nvim_buf_set_option(state.buf, 'modifiable', true)
    api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
    api.nvim_buf_set_option(state.buf, 'modifiable', false)
    if state.win and api.nvim_win_is_valid(state.win) then
        api.nvim_win_set_cursor(state.win, { math.min(state.selected + 1, #lines), 0 })
    end
end

local function open()
    state.files = collect()
    state.query = ''
    state.selected = 1

    local buf = api.nvim_create_buf(false, true)
    api.nvim_buf_set_option(buf, 'bufhidden', 'wipe')
    api.nvim_buf_set_option(buf, 'filetype', 'vimore-finder')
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
    if key == '\27' then
        close()
        return ''
    elseif key == '\r' then
        local file = state.matches[state.selected]
        close()
        if file then vim.cmd.edit(vim.fn.fnameescape(file)) end
        return ''
    elseif key == '\8' or key == '\127' then
        state.query = state.query:sub(1, -2)
        state.selected = 1
        draw()
        return ''
    elseif key == '\21' then -- C-u
        state.query = ''
        state.selected = 1
        draw()
        return ''
    elseif key == '\14' or key == '\16' then -- C-n / C-p
        local d = key == '\14' and 1 or -1
        state.selected = math.max(1, math.min(math.max(1, #state.matches), state.selected + d))
        draw()
        return ''
    elseif #key == 1 and key:match('[%w%.%-%_/]') then
        state.query = state.query .. key
        state.selected = 1
        draw()
        return ''
    end
    return ''
end

vim.on_key(function(key) return handle(key) end, ns)

function M.find_files()
    if state.active then
        close()
        return
    end
    open()
end

return M
