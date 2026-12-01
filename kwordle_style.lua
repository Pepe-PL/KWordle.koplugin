--[[--
Shared look & feel for KWordle: colors (taken from the original main.css),
fonts and small drawing helpers.
--]]

local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local Font = require("ui/font")
local TextWidget = require("ui/widget/textwidget")
local Screen = Device.screen

local Style = {}

local function gray(v)
    if Blitbuffer.Color8 then
        return Blitbuffer.Color8(v)
    end
    return Blitbuffer.gray(1 - v / 255)
end
Style.gray = gray

-- Colors from main.css (converted to grayscale)
Style.C = {
    white         = Blitbuffer.COLOR_WHITE,
    black         = Blitbuffer.COLOR_BLACK,
    background    = gray(0xF5), -- body background #f5f5f5
    border_light  = gray(0xD5), -- #d3d6da
    border_filled = gray(0x8A), -- #878a8c
    border_eval   = gray(0x88), -- #888
    correct       = gray(0x77), -- #777777
    present_cell  = gray(0xDD), -- #dddddd
    present_key   = gray(0xAA), -- #aaaaaa
    key           = gray(0xD5), -- #d3d6da
    indicator_bg  = gray(0xF8), -- #f8f8f8
    bar           = gray(0x88), -- #888
    close         = gray(0xAA), -- #aaa
}

Style.FONT_BOLD = "tfont"    -- NotoSans-Bold
Style.FONT_REGULAR = "cfont" -- NotoSans-Regular

-- Font:getFace() scales sizes by the screen DPI, we want real pixels.
local dpi_ratio
local function getDpiRatio()
    if not dpi_ratio then
        dpi_ratio = Screen:scaleBySize(1000) / 1000
        if dpi_ratio <= 0 then dpi_ratio = 1 end
    end
    return dpi_ratio
end

--- Returns a font face whose size is about `px` screen pixels.
function Style.face(bold, px)
    local size = math.max(6, math.floor(px / getDpiRatio() + 0.5))
    return Font:getFace(bold and Style.FONT_BOLD or Style.FONT_REGULAR, size)
end

--[[--
A tiny cache of TextWidgets so we do not re-render glyph runs on every repaint.
--]]
local TextCache = {}
TextCache.__index = TextCache

function TextCache.new()
    return setmetatable({ widgets = {}, faces = {}, px = {} }, TextCache)
end

--- Registers a named font (e.g. "cell") with a pixel size.
function TextCache:setFont(name, bold, px)
    self.faces[name] = Style.face(bold, px)
    self.px[name] = px
end

function TextCache:get(font, text, color)
    color = color or Style.C.black
    local key = font .. "\1" .. text .. "\1" .. tostring(color:getColor8().a)
    local w = self.widgets[key]
    if not w then
        w = TextWidget:new{
            text = text,
            face = self.faces[font],
            fgcolor = color,
        }
        self.widgets[key] = w
    end
    return w
end

function TextCache:width(font, text)
    return self:get(font, text):getSize().w
end

--- Paints text so that its capital letters are vertically centered on `cy`.
-- @param align "center" (x is the center), "left" (x is left edge) or "right" (x is right edge)
-- @return the text width
function TextCache:draw(bb, font, text, x, cy, align, color)
    local w = self:get(font, text, color)
    local size = w:getSize()
    local baseline = w.getBaseline and w:getBaseline() or math.floor(size.h * 0.75)
    local cap = math.floor((self.px[font] or size.h) * 0.36 + 0.5)
    local dx
    if align == "left" then
        dx = x
    elseif align == "right" then
        dx = x - size.w
    else
        dx = x - math.floor(size.w / 2)
    end
    w:paintTo(bb, dx, cy - (baseline - cap))
    return size.w
end

function TextCache:free()
    for _, w in pairs(self.widgets) do
        if w.free then w:free() end
    end
    self.widgets = {}
end

Style.TextCache = TextCache

--- Filled square (■).
function Style.filledSquare(bb, x, y, size, color)
    bb:paintRect(x, y, size, size, color or Style.C.black)
end

--- Outlined square (□).
function Style.emptySquare(bb, x, y, size, color)
    local t = math.max(1, math.floor(size / 6 + 0.5))
    color = color or Style.C.black
    bb:paintRect(x, y, size, t, color)
    bb:paintRect(x, y + size - t, size, t, color)
    bb:paintRect(x, y, t, size, color)
    bb:paintRect(x + size - t, y, t, size, color)
end

--- Box with background, border and optional rounded corners.
function Style.box(bb, x, y, w, h, bg, border, border_w, radius)
    radius = radius or 0
    if radius > 0 and bb.paintRoundedRect then
        bb:paintRoundedRect(x, y, w, h, bg, radius)
        if border and border_w and border_w > 0 then
            bb:paintBorder(x, y, w, h, border_w, border, radius)
        end
    else
        if border and border_w and border_w > 0 then
            bb:paintRect(x, y, w, h, border)
            bb:paintRect(x + border_w, y + border_w, w - 2 * border_w, h - 2 * border_w, bg)
        else
            bb:paintRect(x, y, w, h, bg)
        end
    end
end

function Style.contains(r, x, y)
    return r and x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h
end

return Style
