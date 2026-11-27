local nvim_win = require('switch_buffer')
vim.api.nvim_set_hl(0, 'BlackOnLightYellowBuffer_2',
                    {ctermbg = 0, fg = '#000000', bg = '#960610', bold = true})

nvim_win.setup({

    marked_path = {
        {"/home/stepan/git_repos/kn7072/GO/concurrency/fan_in", "CurSearch"}, {
            "/home/stepan/git_repos/kn7072/GO/concurrency/heartbeat",
            "BufferLinePickSelected"
        }
    }
})

vim.keymap.set('n', '<leader>b', require('switch_buffer').pick)
