-- Flam "dialog" (1_0_0): image, title, message and two buttons side by side.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local args = nil
local buttons = {}
local focus = 1

function M.create(a)
    args = a
    if a.primary_button_text ~= nil then
        buttons[#buttons + 1] = { label = a.primary_button_text, cb = a.primary_button_cb }
    end
    if a.secondary_button_text ~= nil then
        buttons[#buttons + 1] = { label = a.secondary_button_text, cb = a.secondary_button_cb }
    end
    RT.invalidate()
end

function M.key(key)
    if key == "left" then
        focus = focus - 1
        if focus < 1 then
            focus = #buttons
        end
    elseif key == "right" then
        focus = focus + 1
        if focus > #buttons then
            focus = 1
        end
    elseif key == "ok" then
        local b = buttons[focus]
        if b ~= nil and type(b.cb) == "function" then
            b.cb()
        end
        return true
    else
        return false
    end
    RT.invalidate()
    return true
end

function M.render()
    local imgW, imgH = nil, 0
    if args.img ~= nil then
        imgW, imgH = ui.imageSize(args.img)
        imgH = imgH or 0
    end
    local titleH = ui.textHeight(args.title, 250, 18, true)
    local messageH = ui.textHeight(args.message, 250, 14, false)
    local total = imgH + (imgH > 0 and 8 or 0) + titleH + 6 + messageH + 12 + ui.BUTTON_H
    local y = math.max(4, (ui.H - total) / 2)
    if imgW ~= nil then
        ui.image(args.img, (ui.W - imgW) / 2, y)
        y = y + imgH + 8
    end
    y = y + ui.text(args.title, 35, y, 250, 18, true, ui.colors.white, 1) + 6
    y = y + ui.text(args.message, 35, y, 250, 14, false, ui.colors.text, 1) + 12
    y = math.min(y, ui.H - ui.BUTTON_H - 4)
    local widths, total_w = {}, 0
    for i, b in ipairs(buttons) do
        widths[i] = ui.buttonWidth(b.label, 100)
        total_w = total_w + widths[i]
    end
    local x = (ui.W - total_w - 12 * (#buttons - 1)) / 2
    for i, b in ipairs(buttons) do
        ui.button(b.label, x, y, widths[i], i == focus)
        x = x + widths[i] + 12
    end
end

function M.clean()
    buttons = {}
end

return M
