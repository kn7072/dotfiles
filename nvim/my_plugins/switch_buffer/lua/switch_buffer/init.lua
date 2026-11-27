local M = {}
local core = require("switch_buffer.core")
local config = require("switch_buffer.config")

function M.setup(user_config)

    vim.tbl_extend('force', config, user_config)

    local merged = vim.tbl_extend('force', config, user_config)

    -- Очищаем старую таблицу и копируем в неё новые данные
    for k in pairs(config) do
        config[k] = nil
    end
    for k, v in pairs(merged) do
        config[k] = v
    end
end

function M.pick()
    -- print(vim.inspect(config))
    core.pick()
end
return M
