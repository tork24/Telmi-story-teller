-- Flam "modal-info" (0_9_0): image on the left, title, message and one or two buttons.
-- LEFT/RIGHT move between the buttons (and scroll a long message), OK validates.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local args = nil
local focus = 1
local buttons = {}
local scroll = 0
local exiting = false
local autoSkipTimer = nil
local textX, textW = 16, 288

local function stopAudio()
    if audio.get_status() == "play" then
        exiting = true
        audio.stop()
    end
end

local function audioFeedback(audioState)
    if exiting then
        return
    end
    if audioState == "stop" and args.autoSkipData ~= nil and args.autoSkipData.autoSkipCb ~= nil then
        autoSkipTimer = RT.after(args.autoSkipData.autoSkipDelay or 0, function()
            autoSkipTimer = nil
            stopAudio()
            args.autoSkipData.autoSkipCb()
        end)
    end
end

-- y positions (relative to the column) of each part
local function layout()
    local y = 12
    local titleH = ui.textHeight(args.title, textW, 18, true)
    local titleY = y
    if titleH > 0 then
        y = y + titleH + 8
    end
    local messageY = y
    local messageH = ui.textHeight(args.message, textW, 14, false)
    if messageH > 0 then
        y = y + messageH + 12
    end
    for _, b in ipairs(buttons) do
        b.y = y
        y = y + ui.BUTTON_H + 8
    end
    return titleY, messageY, y
end

function M.create(a)
    args = a
    exiting = false
    if a.image_path ~= nil then
        textX, textW = 162, 150
    end
    if a.primary_button_text ~= nil then
        buttons[#buttons + 1] = { label = a.primary_button_text, cb = a.primary_button_cb, data = a.primary_button_cb_data }
    end
    if a.secondary_button_text ~= nil then
        buttons[#buttons + 1] = { label = a.secondary_button_text, cb = a.secondary_button_cb, data = a.secondary_button_cb_data }
    end
    if a.audio ~= nil then
        Global.requestAudioPlay({ path = a.audio, AFCb = audioFeedback, priority = true, showPause = true })
    end
    RT.invalidate()
end

local function ensureVisible()
    local b = buttons[focus]
    if b ~= nil then
        layout()
        scroll = ui.scrollTo(scroll, b.y, b.y + ui.BUTTON_H, ui.H)
    end
end

function M.key(key)
    if key == "left" then
        if focus > 1 then
            focus = focus - 1
            ensureVisible()
        else
            scroll = math.max(0, scroll - 60)
        end
    elseif key == "right" then
        local _, _, contentH = layout()
        if scroll + ui.H < contentH and (buttons[focus] == nil or buttons[focus].y + ui.BUTTON_H > scroll + ui.H) then
            scroll = math.min(contentH - ui.H, scroll + 60)
        elseif focus < #buttons then
            focus = focus + 1
            ensureVisible()
        end
    elseif key == "ok" then
        local b = buttons[focus]
        if b ~= nil and type(b.cb) == "function" then
            stopAudio()
            b.cb(b.data)
        end
        return true
    else
        return false
    end
    RT.invalidate()
    return true
end

function M.render()
    if args.image_path ~= nil then
        ui.image(args.image_path, 0, 0)
        ui.image("script/mask-154x213.lif", 0, 0)
    end
    local titleY, messageY = layout()
    ui.clip(textX - 4, 0, ui.W - textX + 4, ui.H)
    ui.text(args.title, textX, titleY - scroll, textW, 18, true, ui.colors.white)
    ui.text(args.message, textX, messageY - scroll, textW, 14, false, ui.colors.text)
    for i, b in ipairs(buttons) do
        ui.button(b.label, textX, b.y - scroll, textW, i == focus)
    end
    ui.clip()
end

function M.clean()
    if autoSkipTimer ~= nil then
        autoSkipTimer:del()
        autoSkipTimer = nil
    end
    stopAudio()
    buttons = {}
end

return M
