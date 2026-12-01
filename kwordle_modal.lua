--[[--
Statistics and Credits dialogs, styled like the original KWordle modals:
a light box over a dimmed game screen, with a "×" close button.
--]]

local Device = require("device")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local TextBoxWidget = require("ui/widget/textboxwidget")
local UIManager = require("ui/uimanager")
local Screen = Device.screen

local Style = require("kwordle_style")

local C = Style.C
local floor = math.floor

local CREDITS = table.concat({
    "Game by kurizu",
    "Illusion engine by Penguins184",
    "Additional development by kbarni",
    "",
    "Word lists by:",
    "  - English: Sean Patlan",
    "  - French: Simon Cambier",
    "  - German: Katherine Oelsner",
    "  - Spanish: jeheda",
    "  - Portuguese: Victor Santos",
    "  - Swedish: Jesper Olsson",
    "  - Italian: Napolux",
    "  - Latin: LatinWord Net",
    "  - Polish: Pepe-PL (Hugo0/wordle, SJP.pl, hermitdave/FrequencyWords)",
    "",
    "KOReader plugin port of KWordle made by Pepe-PL",
    "Original game source code: github.com/crizmo/kwordle",
}, "\n")

local KWordleModal = InputContainer:extend{
    name = "KWordleModal",
    covers_fullscreen = true,
    screen = nil, -- the KWordleScreen below
    kind = "stats", -- "stats" or "credits"
    stats = nil,
}

function KWordleModal:init()
    local W, H = Screen:getWidth(), Screen:getHeight()
    self.W, self.H = W, H
    self.dimen = Geom:new{ x = 0, y = 0, w = W, h = H }
    self.ges_events = {
        TapModal = {
            GestureRange:new{
                ges = "tap",
                range = function() return self.dimen end,
            },
        },
    }
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end

    local s = self.screen.s
    local function px(v) return math.max(1, floor(v * s + 0.5)) end
    self.px = px

    self.text = Style.TextCache.new()
    self.text:setFont("h2", true, px(20))
    self.text:setFont("stat_number", true, px(22))
    self.text:setFont("guess_number", true, px(14))
    self.text:setFont("bar", true, px(12))
    self.text:setFont("close", true, px(26))
    self.boxes = {} -- TextBoxWidgets to free
    self.ops = {}   -- drawing operations, relative to the content origin

    self.box_w = math.min(floor(W * 0.85), px(450))
    self.pad = px(15)
    self.inner_w = self.box_w - 2 * self.pad

    local content_h
    if self.kind == "credits" then
        content_h = self:buildCredits()
    else
        content_h = self:buildStats()
    end

    self.box_h = content_h + 2 * self.pad
    self.box_x = floor((W - self.box_w) / 2)
    self.box_y = floor(H * 0.10) -- margin: 10% auto
    if self.box_y + self.box_h > H then
        self.box_y = math.max(0, floor((H - self.box_h) / 2))
    end
    self.box = Geom:new{ x = self.box_x, y = self.box_y, w = self.box_w, h = self.box_h }

    local cw = self.text:width("close", "×")
    self.close_rect = {
        x = self.box_x + self.box_w - px(10) - cw - px(10),
        y = self.box_y,
        w = cw + px(20),
        h = px(40),
    }
end

function KWordleModal:textBox(text, face_px, bold, width, align)
    local w = TextBoxWidget:new{
        text = text,
        face = Style.face(bold, face_px),
        width = width,
        alignment = align or "left",
        fgcolor = C.black,
    }
    self.boxes[#self.boxes + 1] = w
    return w
end

function KWordleModal:addText(font, text, x, cy, align, color)
    self.ops[#self.ops + 1] = { kind = "text", font = font, text = text, x = x, cy = cy, align = align, color = color }
end

function KWordleModal:addWidget(widget, x, y)
    self.ops[#self.ops + 1] = { kind = "widget", widget = widget, x = x, y = y }
end

function KWordleModal:addRect(x, y, w, h, color)
    self.ops[#self.ops + 1] = { kind = "rect", x = x, y = y, w = w, h = h, color = color }
end

function KWordleModal:addHeading(text, y)
    local h = floor(self.text.px.h2 * 1.4)
    self:addText("h2", text, 0, y + floor(h / 2), "left")
    return y + h
end

function KWordleModal:buildStats()
    local px, iw = self.px, self.inner_w
    local stats = self.stats
    local win_pct = stats.gamesPlayed > 0 and floor(stats.gamesWon / stats.gamesPlayed * 100 + 0.5) or 0

    local y = self:addHeading("Statistics", 0)
    y = y + px(12)

    -- Four stat boxes (22% wide, 1% margins), centered
    local values = {
        { stats.gamesPlayed, "PLAYED" },
        { win_pct, "WIN %" },
        { stats.currentStreak, "CURRENT STREAK" },
        { stats.maxStreak, "MAX STREAK" },
    }
    local box_w = floor(iw * 0.22)
    local margin = floor(iw * 0.01)
    local row_w = 4 * (box_w + 2 * margin)
    local x = floor((iw - row_w) / 2)
    local num_h = floor(self.text.px.stat_number * 1.3)
    local label_h = 0
    for _, v in ipairs(values) do
        local bx = x + margin
        self:addText("stat_number", tostring(v[1]), bx + floor(box_w / 2), y + floor(num_h / 2))
        local label = self:textBox(v[2], px(11), false, box_w, "center")
        self:addWidget(label, bx, y + num_h)
        label_h = math.max(label_h, label:getSize().h)
        x = x + box_w + 2 * margin
    end
    y = y + num_h + label_h + px(15)

    y = self:addHeading("Guess Distribution", y)
    y = y + px(12)

    local dist = stats.guessDistribution
    local max_guesses = 0
    for i = 1, 6 do max_guesses = math.max(max_guesses, dist[i] or 0) end
    if max_guesses == 0 then max_guesses = 1 end

    local bar_h = px(18)
    local num_w = floor(iw * 0.10)
    local cont_x = num_w + floor(iw * 0.02)
    local cont_w = floor(iw * 0.85)
    for i = 1, 6 do
        local count = dist[i] or 0
        local pct = math.max(7, floor(count / max_guesses * 100 + 0.5))
        local cy = y + floor(bar_h / 2)
        self:addText("guess_number", tostring(i), floor(num_w / 2), cy)
        local bw = math.max(px(20), floor(cont_w * pct / 100))
        self:addRect(cont_x, y, bw, bar_h, C.bar)
        self:addText("bar", tostring(count), cont_x + bw - px(5), cy, "right", C.white)
        y = y + bar_h + px(8)
    end
    return y
end

function KWordleModal:buildCredits()
    local px, iw = self.px, self.inner_w
    local y = self:addHeading("KWordle", 0)
    y = y + px(6)
    local body = self:textBox(CREDITS, px(13), false, iw, "left")
    self:addWidget(body, 0, y)
    return y + body:getSize().h
end

function KWordleModal:paintTo(bb, x, y)
    -- Game screen dimmed underneath (background-color: rgba(0, 0, 0, 0.4))
    self.screen:paintTo(bb, 0, 0)
    if bb.darkenRect then
        bb:darkenRect(0, 0, self.W, self.H, 0.4)
    end

    local px = self.px
    Style.box(bb, self.box_x, self.box_y, self.box_w, self.box_h, C.background, C.border_eval, px(1))

    local ox, oy = self.box_x + self.pad, self.box_y + self.pad
    for _, op in ipairs(self.ops) do
        if op.kind == "rect" then
            bb:paintRect(ox + op.x, oy + op.y, op.w, op.h, op.color)
        elseif op.kind == "text" then
            self.text:draw(bb, op.font, op.text, ox + op.x, oy + op.cy, op.align, op.color)
        elseif op.kind == "widget" then
            op.widget:paintTo(bb, ox + op.x, oy + op.y)
        end
    end

    local r = self.close_rect
    self.text:draw(bb, "close", "×", r.x + floor(r.w / 2), r.y + floor(r.h / 2), "center", C.close)
end

function KWordleModal:onTapModal(_, ges)
    local p = ges.pos
    if Style.contains(self.close_rect, p.x, p.y) or not Style.contains(self.box, p.x, p.y) then
        self:onClose()
    end
    return true
end

function KWordleModal:onClose()
    UIManager:close(self)
    UIManager:setDirty(self.screen, "ui")
    return true
end

function KWordleModal:onCloseWidget()
    self.text:free()
    for _, w in ipairs(self.boxes) do
        if w.free then w:free() end
    end
    self.boxes = {}
end

return KWordleModal
