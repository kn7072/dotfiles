local M = {}

-- Возвращает (ранг, mark) для пути.
-- Ранг = индекс каталога (1..N) или math.huge для «остальных».
-- mark = соответствующий маркер или "" если не совпало.
function classify(path, marked_paths)
    local best_rank, best_len, best_mark = math.huge, -1, ""
    for i, entry in ipairs(marked_paths) do
        local dir, mark = entry[1], entry[2]
        if path == dir or path:sub(1, #dir + 1) == dir .. "/" then
            if #dir > best_len then
                best_rank, best_len, best_mark = i, #dir, mark
            end
        end
    end
    return best_rank, best_mark
end

function M:get_sorted_table(table_path, marked_paths)

    -- Предвычисляем ключи один раз
    local keyed = {}
    for i, p in ipairs(table_path) do
        local rank, mark = classify(p.buff_path, marked_paths)
        keyed[i] = {
            path = p.buff_path,
            rank = rank,
            mark = mark,
            buf_hndl = p.buf_hndl
        }
    end

    -- print(vim.inspect(keyed))
    -- Сортировка: сначала по рангу каталога, затем по пути
    table.sort(keyed, function(a, b)
        if a.rank ~= b.rank then
            return a.rank < b.rank
        end
        return a.path < b.path
    end)

    -- Формируем итоговую таблицу {{path, mark}, ...}
    local result = {}
    for i, e in ipairs(keyed) do
        result[i] = {path = e.path, mark = e.mark, buf_hndl = e.buf_hndl}
    end

    return result
end

function M:equalize_lengths(rows)

    -- print(vim.inspect(rows))
    local max = 0
    for _, s in ipairs(rows) do
        local w = vim.fn.strdisplaywidth(s)
        if w > max then
            max = w
        end
    end
    local out = {}
    for i, s in ipairs(rows) do
        out[i] = s .. string.rep(" ", max - vim.fn.strdisplaywidth(s))
    end
    return out
end

return M
