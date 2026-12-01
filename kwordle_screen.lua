--[[--
KWordle main screen: header logo, 6x5 letter grid, indicator key, on-screen
keyboard, buttons and footer — the same layout as the original KWordle page.
--]]

local Device = require("device")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local ImageWidget = require("ui/widget/imagewidget")
local InputContainer = require("ui/widget/container/inputcontainer")
local UIManager = require("ui/uimanager")
local Screen = Device.screen

local Game = require("kwordle_game")
local Modal = require("kwordle_modal")
local Style = require("kwordle_style")
local Words = require("kwordle_words")

local C = Style.C
local S = Game.STATES
local floor = math.floor

local VERSION = "1.0.0"

-- Base layout in "CSS pixels" (scaled to the screen at runtime)
local B = {
    pad_top = 16,
    logo_h = 44,
    gap_logo = 18,
    cell = 46, cell_gap = 6, row_gap = 5, cell_border = 2,
    gap_grid = 14,
    ind_h = 30, ind_w = 340,
    gap_ind = 16,
    key_h = 45, key_w = 34, wide_w = 68, key_gap = 8, krow_gap = 9,
    gap_kb = 22,
    btn_h = 30, btn_padx = 12, btn_gap = 14,
    gap_btn = 16,
    footer_h = 14,
    pad_bottom = 8,
}
local BASE_HEIGHT = B.pad_top + B.logo_h + B.gap_logo
    + 6 * B.cell + 5 * B.row_gap + B.gap_grid
    + B.ind_h + B.gap_ind
    + 3 * B.key_h + 2 * B.krow_gap + B.gap_kb
    + B.btn_h + B.gap_btn + B.footer_h + B.pad_bottom
local BASE_WIDTH = 520

local KWordleScreen = InputContainer:extend{
    name = "KWordle",
    covers_fullscreen = true,
    plugin_path = nil, -- set by main.lua
    settings = nil,    -- LuaSettings, set by main.lua
}

function KWordleScreen:init()
    self.text = Style.TextCache.new()
    self.message = nil

    local code = self.settings:readSetting("language") or "en"
    self.lang_index = Words.indexOf(code)

    self.ges_events = {
        TapScreen = {
            GestureRange:new{
                ges = "tap",
                range = function() return self.dimen end,
            },
        },
    }
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end

    self:loadLanguage()
    self:computeLayout()

    -- Resume an unfinished game if there is one
    local saved = self.settings:readSetting("current_game")
    if not (saved and saved.language == self:lang().code and self.game:restore(saved)) then
        self:newGame(true)
    end
end

function KWordleScreen:lang()
    return Words.getLanguage(self.lang_index)
end

function KWordleScreen:loadLanguage()
    local lang = self:lang()
    local words = Words.load(self.plugin_path, lang)
    self.keyboard_rows = Words.keyboardRows(lang)
    self.game = Game.new{
        answers = words.answers,
        accepted = words.accepted,
        alphabet = Words.alphabet(lang),
    }
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------

function KWordleScreen:computeLayout()
    local W, H = Screen:getWidth(), Screen:getHeight()
    self.screen_w, self.screen_h = W, H
    self.dimen = Geom:new{ x = 0, y = 0, w = W, h = H }

    local s = math.min(W / BASE_WIDTH, H / BASE_HEIGHT)
    self.s = s
    local function px(v) return math.max(1, floor(v * s + 0.5)) end
    self.px = px

    -- Fonts
    self.text:free()
    self.text:setFont("cell", true, px(24))
    self.text:setFont("key", true, px(16))
    self.text:setFont("wide", true, px(19))
    self.text:setFont("mini", true, px(10))
    self.text:setFont("ind", true, px(12))
    self.text:setFont("ind_x", true, px(13))
    self.text:setFont("button", true, px(12))
    self.text:setFont("message", true, px(14))
    self.text:setFont("footer", false, px(11))
    self.text:setFont("close", false, px(34))

    local L = {}
    self.layout = L
    self.hits = {}

    local y = floor((H - BASE_HEIGHT * s) / 2) + px(B.pad_top)
    if y < 0 then y = 0 end

    -- Close button (like the Kindle chrome bar "X")
    local close_size = px(44)
    L.close = { x = W - close_size - px(6), y = px(4), w = close_size, h = close_size }
    self:addHit(L.close, function() self:onClose() end)

    -- Logo
    local logo_h = px(B.logo_h)
    local logo_w = floor(logo_h * 1130 / 240)
    if self.logo then self.logo:free() end
    self.logo = ImageWidget:new{
        file = self.plugin_path .. "/wordle-icon.png",
        width = logo_w,
        height = logo_h,
        alpha = true,
    }
    L.logo = { x = floor((W - logo_w) / 2), y = y, w = logo_w, h = logo_h }
    y = y + logo_h + px(B.gap_logo)

    -- Letter grid
    local cell, cgap, rgap = px(B.cell), px(B.cell_gap), px(B.row_gap)
    local grid_w = 5 * cell + 4 * cgap
    local gx = floor((W - grid_w) / 2)
    L.cell_border = math.max(1, px(B.cell_border))
    L.cells = {}
    for r = 1, Game.MAX_ATTEMPTS do
        L.cells[r] = {}
        for c = 1, Game.WORD_LENGTH do
            L.cells[r][c] = { x = gx + (c - 1) * (cell + cgap), y = y, w = cell, h = cell }
        end
        y = y + cell + (r < Game.MAX_ATTEMPTS and rgap or 0)
    end
    L.grid = { x = gx, y = L.cells[1][1].y, w = grid_w, h = y - L.cells[1][1].y }
    y = y + px(B.gap_grid)

    -- Indicator key
    local ind_w = math.min(px(B.ind_w), W - px(16))
    L.ind = { x = floor((W - ind_w) / 2), y = y, w = ind_w, h = px(B.ind_h) }
    y = y + L.ind.h + px(B.gap_ind)

    -- Keyboard
    local key_h, key_w, wide_w, kgap = px(B.key_h), px(B.key_w), px(B.wide_w), px(B.key_gap)
    -- Shrink keys if the widest row would not fit
    local max_units = 0
    for i, row in ipairs(self.keyboard_rows) do
        local units = #row * key_w + (#row - 1) * kgap
        if i == 3 then units = units + 2 * (wide_w + kgap) end
        if units > max_units then max_units = units end
    end
    local avail = W - px(12)
    if max_units > avail then
        local k = avail / max_units
        key_w, wide_w, kgap = floor(key_w * k), floor(wide_w * k), math.max(1, floor(kgap * k))
    end
    L.keys = {}
    local kb_top = y
    for i, row in ipairs(self.keyboard_rows) do
        local items = {}
        if i == 3 then items[#items + 1] = { key = "ENTER", w = wide_w } end
        for _, ch in ipairs(row) do items[#items + 1] = { key = ch, w = key_w } end
        if i == 3 then items[#items + 1] = { key = "BACK", w = wide_w } end
        local row_w = -kgap
        for _, it in ipairs(items) do row_w = row_w + it.w + kgap end
        local x = floor((W - row_w) / 2)
        for _, it in ipairs(items) do
            local k = { x = x, y = y, w = it.w, h = key_h, key = it.key, wide = it.w == wide_w and #it.key > 1 }
            L.keys[#L.keys + 1] = k
            local key = it.key
            -- Slightly enlarged touch area, so gaps between keys are not dead zones
            self:addHit({ x = x - floor(kgap / 2), y = y - floor(px(B.krow_gap) / 2),
                          w = it.w + kgap, h = key_h + px(B.krow_gap) },
                        function() self:onKeyInput(key) end)
            x = x + it.w + kgap
        end
        y = y + key_h + (i < 3 and px(B.krow_gap) or 0)
    end
    L.keyboard = { x = 0, y = kb_top, w = W, h = y - kb_top }
    y = y + px(B.gap_kb)

    -- Buttons
    local buttons = {
        { label = "New Game", cb = function() self:onNewGame() end },
        { label = self:lang().name, cb = function() self:onChangeLanguage() end },
        { label = "Stats", cb = function() self:onShowStats() end },
        { label = "Credits", cb = function() self:onShowCredits() end },
    }
    local bgap = px(B.btn_gap)
    local total = -bgap
    for _, b in ipairs(buttons) do
        b.w = self.text:width("button", b.label) + 2 * px(B.btn_padx)
        total = total + b.w + bgap
    end
    local bx = floor((W - total) / 2)
    L.buttons = {}
    for _, b in ipairs(buttons) do
        local r = { x = bx, y = y, w = b.w, h = px(B.btn_h), label = b.label }
        L.buttons[#L.buttons + 1] = r
        self:addHit(r, b.cb)
        bx = bx + b.w + bgap
    end
    y = y + px(B.btn_h) + px(B.gap_btn)

    -- Footer
    L.footer = { y = y + floor(px(B.footer_h) / 2) }

    -- Message toast (position: fixed; top: 5px)
    L.msg_top = px(5)
end

function KWordleScreen:addHit(rect, cb)
    self.hits[#self.hits + 1] = { rect = rect, cb = cb }
end

---------------------------------------------------------------------------
-- Painting
---------------------------------------------------------------------------

local function cellColors(state)
    if state == S.correct then return C.border_eval, C.correct end
    if state == S.present then return C.border_eval, C.present_cell end
    if state == S.absent then return C.border_eval, C.white end
    if state == S.filled then return C.border_filled, C.white end
    return C.border_light, C.white
end

local function keyColors(state)
    if state == S.correct then return C.border_eval, C.correct end
    if state == S.present then return C.border_eval, C.present_key end
    if state == S.absent then return C.border_eval, C.white end
    return C.key, C.key
end

function KWordleScreen:paintTo(bb, x, y)
    if Screen:getWidth() ~= self.screen_w or Screen:getHeight() ~= self.screen_h then
        self:computeLayout()
    end
    local L, px = self.layout, self.px
    local W, H = self.screen_w, self.screen_h

    bb:paintRect(0, 0, W, H, C.background)

    -- Close "X"
    self.text:draw(bb, "close", "×", L.close.x + floor(L.close.w / 2), L.close.y + floor(L.close.h / 2))

    -- Logo
    if self.logo then
        local sz = self.logo:getSize()
        self.logo:paintTo(bb, L.logo.x + floor((L.logo.w - sz.w) / 2), L.logo.y + floor((L.logo.h - sz.h) / 2))
    end

    -- Grid
    local bw = L.cell_border
    for r = 1, Game.MAX_ATTEMPTS do
        for c = 1, Game.WORD_LENGTH do
            local rect = L.cells[r][c]
            local cell = self.game.grid[r][c]
            local border, bg = cellColors(cell.state)
            Style.box(bb, rect.x, rect.y, rect.w, rect.h, bg, border, bw)
            if cell.letter ~= "" then
                local cx, cy = rect.x + floor(rect.w / 2), rect.y + floor(rect.h / 2)
                local lw = self.text:draw(bb, "cell", Game.upper(cell.letter), cx, cy)
                if cell.state == S.correct or cell.state == S.present then
                    -- ■ / □ indicator at the top-left of the letter
                    local q = px(7)
                    local qx = cx - floor(lw / 2) - q - px(1)
                    local qy = cy - floor(self.text.px.cell * 0.36) - floor(q / 3)
                    if cell.state == S.correct then
                        Style.filledSquare(bb, qx, qy, q)
                    else
                        Style.emptySquare(bb, qx, qy, q)
                    end
                end
            end
        end
    end

    -- Indicator key: ■ = Correct spot  □ = Wrong spot  × = Not in word
    self:paintIndicatorKey(bb)

    -- Keyboard
    for _, k in ipairs(L.keys) do
        self:paintKey(bb, k)
    end

    -- Buttons
    for _, b in ipairs(L.buttons) do
        Style.box(bb, b.x, b.y, b.w, b.h, C.key, C.key, px(1), px(3))
        self.text:draw(bb, "button", b.label, b.x + floor(b.w / 2), b.y + floor(b.h / 2))
    end

    -- Footer
    self.text:draw(bb, "footer", "KWordle v" .. VERSION .. " - Wordle for KOReader", floor(W / 2), L.footer.y)

    -- Message toast
    if self.message then
        local r = self:messageRect()
        Style.box(bb, r.x, r.y, r.w, r.h, C.background, C.border_light, px(1), px(5))
        self.text:draw(bb, "message", self.message, r.x + floor(r.w / 2), r.y + floor(r.h / 2))
    end
end

function KWordleScreen:messageRect()
    local px = self.px
    local W = self.screen_w
    local tw = self.message and self.text:width("message", self.message) or 0
    local w = math.max(math.min(floor(W * 0.8), px(300)), tw + 2 * px(12))
    w = math.min(w, W - px(8))
    local h = self.text.px.message + 2 * px(10)
    return Geom:new{ x = floor((W - w) / 2), y = self.layout.msg_top, w = w, h = h }
end

function KWordleScreen:paintIndicatorKey(bb)
    local L, px, text = self.layout, self.px, self.text
    local r = L.ind
    Style.box(bb, r.x, r.y, r.w, r.h, C.indicator_bg, C.border_light, px(1), px(3))

    local q = px(7)
    local sp = px(5)   -- space between symbol and text
    local gap = px(12) -- space between the three items
    local items = {
        { sym = "filled", label = "= Correct spot" },
        { sym = "empty", label = "= Wrong spot" },
        { sym = "x", label = "= Not in word" },
    }
    local total = -gap
    for _, it in ipairs(items) do
        it.sym_w = it.sym == "x" and text:width("ind_x", "×") or q
        it.w = it.sym_w + sp + text:width("ind", it.label)
        total = total + it.w + gap
    end
    local x = r.x + floor((r.w - total) / 2)
    local cy = r.y + floor(r.h / 2)
    for _, it in ipairs(items) do
        if it.sym == "filled" then
            Style.filledSquare(bb, x, cy - floor(q / 2), q)
        elseif it.sym == "empty" then
            Style.emptySquare(bb, x, cy - floor(q / 2), q)
        else
            text:draw(bb, "ind_x", "×", x, cy, "left")
        end
        text:draw(bb, "ind", it.label, x + it.sym_w + sp, cy, "left")
        x = x + it.w + gap
    end
end

function KWordleScreen:paintKey(bb, k)
    local px, text = self.px, self.text
    local cx, cy = k.x + floor(k.w / 2), k.y + floor(k.h / 2)
    if k.key == "ENTER" or k.key == "BACK" then
        Style.box(bb, k.x, k.y, k.w, k.h, C.key, C.key, px(1), px(4))
        text:draw(bb, "wide", k.key == "ENTER" and "✓" or "←", cx, cy)
        return
    end

    local state = self.game.keyboard[k.key] or S.unused
    local border, bg = keyColors(state)
    Style.box(bb, k.x, k.y, k.w, k.h, bg, border, px(1), px(4))

    local label = Game.upper(k.key)
    if state == S.unused then
        text:draw(bb, "key", label, cx, cy)
        return
    end

    -- Letter followed by a small superscript ■ / □ / ×
    local lw = text:width("key", label)
    local q = px(6)
    local iw = state == S.absent and text:width("mini", "×") or q
    local gap = px(1)
    local lx = cx - floor((lw + gap + iw) / 2)
    text:draw(bb, "key", label, lx, cy, "left")
    local ix = lx + lw + gap
    local top = cy - floor(text.px.key * 0.36)
    if state == S.correct then
        Style.filledSquare(bb, ix, top, q)
    elseif state == S.present then
        Style.emptySquare(bb, ix, top, q)
    else
        text:draw(bb, "mini", "×", ix, top + floor(text.px.mini * 0.36), "left")
    end
end

---------------------------------------------------------------------------
-- Refresh helpers
---------------------------------------------------------------------------

function KWordleScreen:refresh(region, mode)
    mode = mode or "ui"
    if region then
        UIManager:setDirty(self, function() return mode, region end)
    else
        UIManager:setDirty(self, function() return mode, self.dimen end)
    end
end

function KWordleScreen:rowRegion()
    local r = math.min(self.game.attempt + 1, Game.MAX_ATTEMPTS)
    local first = self.layout.cells[r][1]
    return Geom:new{ x = self.layout.grid.x, y = first.y, w = self.layout.grid.w, h = first.h }
end

---------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------

function KWordleScreen:showMessage(message, timeout)
    self:clearMessage(true)
    self.message = message
    self._hide_message = function()
        self._hide_message = nil
        self:clearMessage()
    end
    UIManager:scheduleIn(timeout, self._hide_message)
end

--- Hides the message. Returns the area that needs a refresh (or nil).
function KWordleScreen:clearMessage(silent)
    if self._hide_message then
        UIManager:unschedule(self._hide_message)
        self._hide_message = nil
    end
    if not self.message then return nil end
    local region = self:messageRect()
    self.message = nil
    if not silent then
        self:refresh(region)
    end
    return region
end

---------------------------------------------------------------------------
-- Game actions
---------------------------------------------------------------------------

function KWordleScreen:onKeyInput(key)
    if self.game.over then return true end

    if key == "ENTER" then
        self:submitGuess()
        return true
    end

    -- Typing clears any existing message
    local msg_region = self:clearMessage(true)
    local changed
    if key == "BACK" then
        changed = self.game:deleteLetter()
    else
        changed = self.game:addLetter(key)
    end
    if changed then self:saveGame(false) end
    local region = self:rowRegion()
    if msg_region then region = region:combine(msg_region) end
    self:refresh(region)
    return true
end

function KWordleScreen:submitGuess()
    local result = self.game:submit()
    if result == "not_enough" then
        self:showMessage("Not enough letters", 2)
    elseif result == "invalid" then
        self:showMessage("Not in word list", 2)
    elseif result == "won" then
        self:showMessage("You won!", 5)
        self:updateStatistics(true)
    elseif result == "lost" then
        self:showMessage("Game over! The word was " .. self.game.target, 5)
        self:updateStatistics(false)
    else
        self:clearMessage(true)
    end
    self:saveGame(true)
    self:refresh()
end

function KWordleScreen:newGame(silent)
    self:clearMessage(true)
    self.game:reset()
    self:saveGame(true)
    if not silent then
        self:refresh(nil, "flashui")
    end
end

function KWordleScreen:onNewGame()
    self:newGame()
    return true
end

function KWordleScreen:onChangeLanguage()
    self.lang_index = self.lang_index % #Words.LANGUAGES + 1
    self.settings:saveSetting("language", self:lang().code)
    self:loadLanguage()
    self:computeLayout()
    self:newGame()
    return true
end

function KWordleScreen:onShowStats()
    UIManager:show(Modal:new{ screen = self, kind = "stats", stats = self:loadStatistics() }, "ui")
    return true
end

function KWordleScreen:onShowCredits()
    UIManager:show(Modal:new{ screen = self, kind = "credits" }, "ui")
    return true
end

---------------------------------------------------------------------------
-- Statistics & persistence
---------------------------------------------------------------------------

function KWordleScreen:loadStatistics()
    local stats = self.settings:readSetting("stats")
    if type(stats) ~= "table" then
        stats = {}
    end
    stats.gamesPlayed = stats.gamesPlayed or 0
    stats.gamesWon = stats.gamesWon or 0
    stats.currentStreak = stats.currentStreak or 0
    stats.maxStreak = stats.maxStreak or 0
    stats.guessDistribution = stats.guessDistribution or { 0, 0, 0, 0, 0, 0 }
    for i = 1, 6 do
        stats.guessDistribution[i] = stats.guessDistribution[i] or 0
    end
    return stats
end

function KWordleScreen:updateStatistics(won)
    local stats = self:loadStatistics()
    stats.gamesPlayed = stats.gamesPlayed + 1
    if won then
        stats.gamesWon = stats.gamesWon + 1
        stats.currentStreak = stats.currentStreak + 1
        local i = self.game.attempt
        stats.guessDistribution[i] = (stats.guessDistribution[i] or 0) + 1
        if stats.currentStreak > stats.maxStreak then
            stats.maxStreak = stats.currentStreak
        end
    else
        stats.currentStreak = 0
    end
    self.settings:saveSetting("stats", stats)
    self.settings:flush()
end

function KWordleScreen:saveGame(flush)
    local data = self.game:serialize()
    data.language = self:lang().code
    self.settings:saveSetting("current_game", data)
    if flush then self.settings:flush() end
end

---------------------------------------------------------------------------
-- Input & lifecycle
---------------------------------------------------------------------------

function KWordleScreen:onTapScreen(_, ges)
    local p = ges.pos
    for _, hit in ipairs(self.hits) do
        if Style.contains(hit.rect, p.x, p.y) then
            hit.cb()
            return true
        end
    end
    return true
end

-- Physical / Bluetooth / emulator keyboard support
local KEY_ENTER = { Press = true, Enter = true, Return = true }
local KEY_BACKSPACE = { Del = true, Backspace = true, BackSpace = true, Delete = true }

function KWordleScreen:onKeyPress(key)
    local name = key and key.key
    if type(name) == "string" then
        if KEY_ENTER[name] then
            return self:onKeyInput("ENTER")
        elseif KEY_BACKSPACE[name] then
            return self:onKeyInput("BACK")
        else
            local lower = name:lower()
            if self.game.keyboard[lower] ~= nil then
                return self:onKeyInput(lower)
            end
        end
    end
    return InputContainer.onKeyPress(self, key)
end

function KWordleScreen:onScreenResize()
    self:computeLayout()
    self:refresh(nil, "full")
end

function KWordleScreen:onClose()
    UIManager:close(self, "full")
    return true
end

function KWordleScreen:onCloseWidget()
    self:clearMessage(true)
    self:saveGame(true)
    self.text:free()
    if self.logo then
        self.logo:free()
        self.logo = nil
    end
end

return KWordleScreen
