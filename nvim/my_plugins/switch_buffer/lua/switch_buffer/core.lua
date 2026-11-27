local api = vim.api
local fn = vim.fn
local utils = require("switch_buffer.utils")
local config = require("switch_buffer.config")
local M = {}

function M.get_all_displayed_buffers()
    local buffers_info = {}
    for _, buf_hndl in ipairs(vim.api.nvim_list_bufs()) do
        if api.nvim_buf_is_loaded(buf_hndl) and vim.bo[buf_hndl].buflisted then
            -- print(api.nvim_buf_get_name(buf_hndl))
            local buffer_name_i = api.nvim_buf_get_name(buf_hndl)
            -- local buffer_name_i = fn.fnamemodify(
            --                           api.nvim_buf_get_name(buf_hndl), ":t")
            if buffer_name_i ~= '' then
                table.insert(buffers_info,
                             {buf_hndl = buf_hndl, buff_path = buffer_name_i})
            end
        end
    end
    return buffers_info
end

local function get_char()
    -- https://vimhelp.org/builtin.txt.html
    local ok, char = pcall(fn.getchar)

    return ok and fn.nr2char(char) or nil
end

local function set_mapping(buf, buffers_info)
    local mappings = {q = "close()", ["<cr>"] = "zoom()"}
    local buffers_maps = {}
    local buffers_lines = {}

    for k, v in pairs(mappings) do
        api.nvim_buf_set_keymap(buf, 'n', k,
                                ':lua require"switch_buffer".' .. v .. '<cr>',
                                {nowait = true, noremap = true, silent = true})
    end

    local other_chars = config.chars
    local char_index = 1
    -- for buff_hd, buff_name in spairs(buffers_info, fun_order) do
    for _, table_i in pairs(buffers_info) do
        -- print(vim.inspect(table_i))
        local current_char = other_chars[char_index]
        buffers_maps[current_char] = table_i.buf_hndl
        local row = string.format(" %s | <C-%s> | %s ", other_chars[char_index],
                                  other_chars[char_index], table_i.path)
        table.insert(buffers_lines, row)
        char_index = char_index + 1
    end

    return buffers_maps, buffers_lines
end

local function get_max_length(tbl)
    local max_length_buffer_name = -1
    for _, buffer_name_i in pairs(tbl) do
        -- https://stackoverflow.com/questions/43125333/lua-string-length-cyrillic-in-utf8
        local len_buffer_name = #(buffer_name_i):gsub('[\128-\191]', '')
        if len_buffer_name > max_length_buffer_name then
            max_length_buffer_name = len_buffer_name
        end
    end
    return max_length_buffer_name
end

function M.open_window(plugin_buffer, buffers_info, sorted_buffers)
    local ns_id = vim.api.nvim_create_namespace('my_plugin_highlights')
    -- выбирать наибольшее окно если в текущее не помещается информация
    local current_win = api.nvim_get_current_win()
    local window_width = get_max_length(buffers_info)
    local count_row = #vim.tbl_values(buffers_info)

    -- выравнивание по длинне стоки
    local equal_lengths_buff = utils:equalize_lengths(buffers_info)

    api.nvim_buf_set_lines(plugin_buffer, 0, -1, false, equal_lengths_buff)
    for i, line_text in ipairs(equal_lengths_buff) do
        -- Строки в Lua начинаются с 1, но API Neovim использует индексацию с 0, поэтому нужно i - 1
        -- end_col — это байтовая позиция, #line_text получает длину в байтах (в данном случае для чистого ASCII всё в порядке)
        local hl_path = sorted_buffers[i].mark
        api.nvim_buf_set_extmark(plugin_buffer, ns_id, i - 1, 0, {
            end_col = #line_text, --  - 2 * i,
            hl_group = hl_path ~= "" and hl_path or config.default_hl -- Здесь укажите группу цветов, например 'Error', 'String' и т.д.
        })
    end

    local window_opt = {
        win = current_win,
        -- split = 'left',
        style = "minimal",
        border = {"╔", "═", "╗", "║", "╝", "═", "╚", "║"},
        -- relative = "editor",
        relative = "win",
        focusable = false, -- ввод текста не возможен
        width = window_width + 0,
        height = count_row + 0,
        row = 1,
        col = 5
    }

    local border_win = api.nvim_open_win(plugin_buffer, false, window_opt)
    api.nvim_win_set_option(border_win, 'winhl', 'Normal:' .. config.normal_hl)
    api.nvim_win_set_option(border_win, 'diff', false)

    -- We need to redraw here, otherwise the floats won't show up
    vim.cmd('redraw')
    return border_win
end

function M.close(window, buffer)
    api.nvim_win_close(window, true)
    api.nvim_buf_delete(buffer, {force = true})
end

-- Configures the plugin by merging the given settings into the default ones.
function M.setup(user_config)
    config = vim.tbl_extend('force', config, user_config)
end

function M.pick()
    local plugin_buffer = api.nvim_create_buf(false, true)
    local buffers_info = M.get_all_displayed_buffers()
    local sorted_buffers = utils:get_sorted_table(buffers_info,
                                                  config.marked_path)
    local used_character, buffers_lines =
        set_mapping(plugin_buffer, sorted_buffers)

    local buffers_window = M.open_window(plugin_buffer, buffers_lines,
                                         sorted_buffers)

    local key = get_char()
    -- print(key)
    -- print(vim.fn.keytrans(key))

    local keytrans = vim.fn.keytrans(key)
    -- если подпадает под регулярку - значит зажат контр + буква - закрываем буфер
    local k_match = keytrans:match("<C%-(%u)>")
    local k_without_ctrl = k_match and k_match:lower() or "?"

    -- if keytrans == "<C-R>" then
    --     print("ok")
    -- end

    local chosen_buffer_to_focus = vim.tbl_get(used_character, key)
    local chosen_buffer_to_close = vim.tbl_get(used_character, k_without_ctrl)
    if chosen_buffer_to_focus then
        api.nvim_set_current_buf(chosen_buffer_to_focus)
    elseif chosen_buffer_to_close then
        api.nvim_buf_delete(chosen_buffer_to_close, {force = true})
    end

    if not key or key == config.escape then
        M.close(buffers_window, plugin_buffer)
        return
    end

    -- -- if key == "a" then
    --     M.close(buffers_window, plugin_buffer)
    -- end
    M.close(buffers_window, plugin_buffer)
end

return M
