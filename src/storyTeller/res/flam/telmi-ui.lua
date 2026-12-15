-- Telmi OS : drawing helpers for the Flam UI modules.
-- Coordinates are in the Flam "window" space: 320x212, below the 28px header.

local RT = FLAM
local ui = {}

ui.W = 320
ui.H = 212
ui.TOP = 28

ui.colors = {
    black = { 0, 0, 0 },
    white = { 255, 255, 255 },
    text = { 239, 237, 234 },
    dim = { 140, 136, 130 },
    grey = { 167, 159, 142 },
    darkGrey = { 60, 58, 56 },
    panel = { 32, 32, 32 },
    accent = { 251, 189, 42 },
    accentText = { 37, 16, 58 }
}

local sizeCache = {}

function ui.imageSize(name)
    local path = RT.imagePath(name)
    if path == nil then
        return nil
    end
    local cached = sizeCache[path]
    if cached == nil then
        local w, h = host.imageSize(path)
        cached = w and { w, h } or false
        sizeCache[path] = cached
    end
    if cached then
        return cached[1], cached[2]
    end
    return nil
end

-- Draws the image `name` (Flam name, ".lif") at window coordinates. w/h: optional target size.
function ui.image(name, x, y, w, h, alpha)
    local path = RT.imagePath(name)
    if path == nil then
        return false
    end
    return host.image(path, x, ui.TOP + y, w, h, alpha or 255)
end

-- Draws the image centered on (cx, cy), optionally zoomed (1 = 100%).
function ui.imageCentered(name, cx, cy, zoom, alpha)
    local w, h = ui.imageSize(name)
    if w == nil then
        return false
    end
    zoom = zoom or 1
    local zw, zh = w * zoom, h * zoom
    return ui.image(name, cx - zw / 2, cy - zh / 2, zw, zh, alpha)
end

function ui.text(str, x, y, w, size, bold, color, align, maxLines, alpha)
    if str == nil or str == "" then
        return 0
    end
    color = color or ui.colors.text
    return host.text(tostring(str), x, ui.TOP + y, w, size or 16, bold and true or false,
            color[1], color[2], color[3], align or 0, maxLines or 0, alpha or 255)
end

function ui.textHeight(str, w, size, bold)
    if str == nil or str == "" then
        return 0
    end
    return (host.textHeight(tostring(str), w, size or 16, bold and true or false))
end

function ui.textWidth(str, size, bold)
    if str == nil or str == "" then
        return 0
    end
    return host.textWidth(tostring(str), size or 16, bold and true or false)
end

function ui.rect(x, y, w, h, color, alpha)
    color = color or ui.colors.black
    host.rect(x, ui.TOP + y, w, h, color[1], color[2], color[3], alpha or 255)
end

function ui.clip(x, y, w, h)
    if x == nil then
        host.clip()
    else
        host.clip(x, ui.TOP + y, w, h)
    end
end

-- Button: returns its height. style: focused / disabled.
ui.BUTTON_H = 26

function ui.buttonWidth(label, minWidth)
    return math.max(minWidth or 0, ui.textWidth(label, 14, true) + 28)
end

function ui.button(label, x, y, w, focused, disabled)
    local bg = focused and ui.colors.accent or ui.colors.darkGrey
    local fg = focused and ui.colors.accentText or (disabled and ui.colors.dim or ui.colors.white)
    if disabled and not focused then
        bg = ui.colors.panel
    end
    ui.rect(x + 2, y, w - 4, ui.BUTTON_H, bg)
    ui.rect(x, y + 2, w, ui.BUTTON_H - 4, bg)
    ui.text(label, x + 6, y + 4, w - 12, 14, true, fg, 1, 1)
    return ui.BUTTON_H
end

-- Arrow pointing to the focused entry
function ui.arrow(x, y)
    if not ui.image("script/arrow-right-ui-000.lif", x, y) then
        ui.rect(x + 4, y + 6, 10, 8, ui.colors.white)
    end
end

-- Progress bar (0-100)
function ui.progress(x, y, w, value, colorBg, colorFg)
    value = math.max(0, math.min(100, tonumber(value) or 0))
    ui.rect(x, y, w, 4, colorBg or ui.colors.grey)
    ui.rect(x, y, math.floor(w * value / 100), 4, colorFg or ui.colors.accent)
end

-- Returns the new scroll offset so that [top, bottom] is visible in a view of height viewH.
function ui.scrollTo(scroll, top, bottom, viewH, margin)
    margin = margin or 8
    if top - margin < scroll then
        scroll = top - margin
    elseif bottom + margin > scroll + viewH then
        scroll = bottom + margin - viewH
    end
    return math.max(0, scroll)
end

function ui.formatTime(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return ui
