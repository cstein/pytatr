-- Show .tasks/<ID>/TASK.md for a TICKET(<ID>) reference in a floating buffer.
local M = {}

local PATTERN = "TICKET%(([%w_%-]+)%)"

-- ID from a TICKET(...) under the cursor, or nil.
local function id_under_cursor()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  local init = 1
  while true do
    local s, e, id = line:find(PATTERN, init)
    if not s then
      return nil
    end
    if col >= s and col <= e then
      return id
    end
    init = e + 1
  end
end

-- ID from the visual selection: either TICKET(<ID>) or the bare ID.
local function id_from_selection()
  local text = table.concat(vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() }), "\n")
  return text:match(PATTERN) or text:match("^%s*([%w_%-]+)%s*$")
end

local function find_task(id)
  local start = vim.fn.expand("%:p:h")
  if start == "" then
    start = vim.uv.cwd()
  end
  local dirs = vim.fs.find(".tasks", { upward = true, path = start, type = "directory" })
  local path = dirs[1] and (dirs[1] .. "/" .. id .. "/TASK.md")
  if path and vim.uv.fs_stat(path) then
    return path
  end
end

function M.show(id)
  local path = find_task(id)
  if not path then
    vim.notify("No TASK.md found for ticket " .. id, vim.log.levels.WARN)
    return
  end

  -- Edit the real file: :w saves, :wq saves and closes, :q! discards.
  local loaded = vim.fn.bufloaded(path) == 1
  local buf = vim.fn.bufadd(path)
  vim.fn.bufload(buf)
  vim.bo[buf].filetype = "markdown"
  if not loaded then
    vim.bo[buf].buflisted = false
    vim.bo[buf].bufhidden = "wipe"
  end

  local width = math.min(90, vim.o.columns - 4)
  local height = math.min(30, vim.o.lines - 6)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = "rounded",
    title = " " .. id .. " ",
    title_pos = "center",
  })
  vim.wo[win].wrap = true

  local leave
  -- Quick dismiss, but never throw away unsaved edits.
  local close = function()
    if not vim.api.nvim_win_is_valid(win) then
      return
    end
    if vim.bo[buf].modified then
      vim.notify("Unsaved changes: :wq to save, :q! to discard", vim.log.levels.WARN)
      return
    end
    pcall(vim.api.nvim_del_autocmd, leave)
    vim.api.nvim_win_close(win, false)
  end
  for _, key in ipairs({ "q", "<Esc>", "K" }) do
    vim.keymap.set("n", key, close, { buffer = buf, nowait = true })
  end
  leave = vim.api.nvim_create_autocmd("WinLeave", {
    buffer = buf,
    callback = function()
      if not vim.bo[buf].modified then
        vim.schedule(close)
      end
    end,
  })
end

-- K in normal mode: ticket under cursor, otherwise the usual K behaviour.
function M.hover()
  local id = id_under_cursor()
  if id then
    return M.show(id)
  end
  if #vim.lsp.get_clients({ bufnr = 0 }) > 0 then
    vim.lsp.buf.hover()
  else
    vim.cmd("normal! K")
  end
end

-- K in visual mode: ticket from the marked text.
function M.hover_selection()
  local id = id_from_selection()
  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  if id then
    M.show(id)
  else
    vim.notify("Selection is not a ticket", vim.log.levels.WARN)
  end
end

-- Mouse click: open only when the click lands on a TICKET(...).
function M.click()
  local id = id_under_cursor()
  if id then
    M.show(id)
  end
end

-- Create a ticket with tatr from "TICKET <title>" on the current line,
-- rewriting it to "TICKET(<ID>): <title>".
function M.create()
  if vim.fn.executable("tatr") == 0 then
    vim.notify("tatr is not available", vim.log.levels.WARN)
    return
  end
  local line = vim.api.nvim_get_current_line()
  local s, e, title = line:find("TICKET:?%s+(.-)%s*$")
  if not s or title == "" then
    vim.notify("No 'TICKET <title>' on this line", vim.log.levels.WARN)
    return
  end
  local start = vim.fn.expand("%:p:h")
  if start == "" then
    start = vim.uv.cwd()
  end
  local tasks = vim.fs.find(".tasks", { upward = true, path = start, type = "directory" })[1]
  if not tasks then
    vim.notify("No .tasks folder found (run 'tatr init')", vim.log.levels.WARN)
    return
  end
  local res = vim.system({ "tatr", "-f", tasks, "create", title }, { cwd = vim.fs.dirname(tasks), text = true }):wait()
  local id = vim.trim(res.stdout or ""):match("([%w_%-]+)$")
  if res.code ~= 0 or not id then
    vim.notify("tatr create failed: " .. (res.stderr or ""), vim.log.levels.ERROR)
    return
  end
  vim.api.nvim_set_current_line(line:sub(1, s - 1) .. "TICKET(" .. id .. "): " .. title .. line:sub(e + 1))
  M.show(id)
end

-- Highlighting: TICKET(<ID>) with an existing TASK.md gets a lighter comment colour.
local ns = vim.api.nvim_create_namespace("tatr")

local function set_hl()
  local c = vim.api.nvim_get_hl(0, { name = "@comment", link = false })
  if not c.fg then
    c = vim.api.nvim_get_hl(0, { name = "Comment", link = false })
  end
  local fg = c.fg or 0x808080
  -- blend 40% towards white
  local function ch(shift)
    local v = bit.band(bit.rshift(fg, shift), 0xff)
    return bit.lshift(math.floor(v + (255 - v) * 0.4), shift)
  end
  vim.api.nvim_set_hl(0, "TatrTicket", { fg = ch(16) + ch(8) + ch(0), italic = c.italic, underline = true })
end

local function highlight(buf)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for lnum, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    local init = 1
    while true do
      local s, e, id = line:find(PATTERN, init)
      if not s then
        break
      end
      if find_task(id) then
        vim.api.nvim_buf_set_extmark(buf, ns, lnum - 1, s - 1, { end_col = e, hl_group = "TatrTicket" })
      end
      init = e + 1
    end
  end
end

function M.setup()
  set_hl()
  local group = vim.api.nvim_create_augroup("tatr", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_hl })
  vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "TextChanged", "InsertLeave" }, {
    group = group,
    callback = function(ev)
      if vim.bo[ev.buf].buftype == "" then
        highlight(ev.buf)
      end
    end,
  })
end

return M
