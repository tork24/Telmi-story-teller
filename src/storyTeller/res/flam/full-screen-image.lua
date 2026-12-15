-- Flam "full-screen-image": shows an image (LEFT/RIGHT scroll it when it is taller than the screen).

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local args = nil
local scroll = 0

function M.display(a)
    args = a
    if a.cb ~= nil then
        Global.setBackBehavior(a.cb)
    end
    RT.invalidate()
end

M.create = M.display

function M.setBackBehavior(backCallback)
    Global.setBackBehavior(backCallback)
end

local function scale()
    local w, h = ui.imageSize(args.image_path)
    if w == nil then
        return nil
    end
    -- huge images (posters...): fit the width of the screen
    local zoom = math.min(1, ui.W / w)
    return w * zoom, h * zoom
end

function M.key(key)
    local _, h = scale()
    if h == nil or h <= ui.H then
        return false
    end
    if key == "left" then
        scroll = math.max(0, scroll - 60)
    elseif key == "right" then
        scroll = math.min(h - ui.H, scroll + 60)
    else
        return false
    end
    RT.invalidate()
    return true
end

function M.render()
    local w, h = scale()
    if w == nil then
        return
    end
    local y = h > ui.H and -scroll or (ui.H - h) / 2
    ui.clip(0, 0, ui.W, ui.H)
    ui.image(args.image_path, (ui.W - w) / 2, y, w, h)
    ui.clip()
end

function M.clean()
    args = nil
end

return M
