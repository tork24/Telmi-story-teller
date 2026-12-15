-- Flam "detail": detail of an inventory item (image, title, description, data, buttons).

local RT = FLAM
local ui = require("telmi-ui")

local detail = {}

local args = nil
local item = nil
local buttons = {}
local focus = nil
local scroll = 0
local playing = nil
local textX, textW = 16, 288

local function stopPlaying()
    playing = nil
    RT.invalidate()
end

local function audioFeedback(audioState)
    if audioState == "stop" and playing ~= nil then
        stopPlaying()
    end
end

local function playButton(button, path)
    if playing == button then
        Global.requestAudioStop(true, true)
        stopPlaying()
    else
        Global.requestAudioStop(true, true)
        playing = button
        Global.requestAudioPlay({ path = path, AFCb = audioFeedback, priority = true, showPause = false })
        RT.invalidate()
    end
end

local function dataRows()
    local rows = item.data
    if rows == nil and item.saved ~= nil then
        rows = item.saved.data
    end
    local result = {}
    if type(rows) == "table" then
        for _, d in ipairs(rows) do
            if d.label ~= nil and d.value ~= nil and d.max ~= nil and d.type ~= nil then
                result[#result + 1] = d
            end
        end
    end
    return result
end

-- computes the y position of each part, returns the content height
local function layout()
    local y = 12
    detail.titleY = y
    y = y + ui.textHeight(item.title, textW, 20, true) + 10
    for _, b in ipairs(buttons) do
        b.y = y
        y = y + ui.BUTTON_H + 8
    end
    detail.descriptionY = y
    local h = ui.textHeight(item.description, textW, 14, false)
    if h > 0 then
        y = y + h + 10
    end
    detail.dataY = y
    y = y + #dataRows() * 40
    return y
end

function detail.create(a)
    args = a or {}
    item = args.item or {}
    local hideUse = true
    if args.hideUse ~= nil then
        hideUse = args.hideUse
    end
    if item.detailImg ~= nil then
        textX, textW = 100, 208
    end

    if item.hasFullscreen then
        buttons[#buttons + 1] = {
            label = "Voir",
            action = function()
                Global.setBackModule({ name = "detail", version = "", args = args })
                Global.load_module("full-screen-image", "").display({
                    image_path = item.fullscreenImage or item.detailImg
                })
            end
        }
    end
    local audioUse = args.overrideAudio or item.audio_use
    if hideUse == false and (audioUse ~= nil or args.overrideCallback ~= nil) then
        local b = { label = "Utiliser" }
        if args.overrideCallback ~= nil then
            b.action = function()
                local call = args.overrideCallback
                Global.cleanCurrentModule()
                call()
            end
        else
            b.action = function()
                playButton(b, audioUse)
            end
        end
        buttons[#buttons + 1] = b
    end
    if item.audio_description ~= nil then
        local b = { label = "Écouter la description" }
        b.action = function()
            playButton(b, item.audio_description)
        end
        buttons[#buttons + 1] = b
    end

    if args.backModule ~= nil then
        Global.setBackModule(args.backModule)
    elseif args.backBehavior ~= nil then
        Global.setBackBehavior(args.backBehavior)
    end
    RT.invalidate()
end

function detail.key(key)
    local contentH = layout()
    if key == "left" then
        if focus ~= nil and focus > 1 then
            focus = focus - 1
            scroll = ui.scrollTo(scroll, buttons[focus].y, buttons[focus].y + ui.BUTTON_H, ui.H)
        else
            focus = nil
            scroll = math.max(0, scroll - 80)
        end
    elseif key == "right" then
        if focus == nil and #buttons > 0 then
            focus = 1
            scroll = ui.scrollTo(scroll, buttons[1].y, buttons[1].y + ui.BUTTON_H, ui.H)
        elseif focus ~= nil and focus < #buttons then
            focus = focus + 1
            scroll = ui.scrollTo(scroll, buttons[focus].y, buttons[focus].y + ui.BUTTON_H, ui.H)
        else
            scroll = math.max(0, math.min(contentH + 12 - ui.H, scroll + 80))
        end
    elseif key == "ok" then
        if focus ~= nil and buttons[focus] ~= nil then
            buttons[focus].action()
        end
        return true
    else
        return false
    end
    RT.invalidate()
    return true
end

function detail.render()
    if item.detailImg ~= nil then
        ui.image(item.detailImg, 0, 0)
        ui.image("script/mask-154x213.lif", 0, 0)
    end
    layout()
    ui.clip(textX - 4, 0, ui.W - textX + 4, ui.H)
    ui.text(item.title, textX, detail.titleY - scroll, textW, 20, true, ui.colors.white)
    for i, b in ipairs(buttons) do
        local label = b.label
        if playing == b then
            label = "Arrêter"
        end
        ui.button(label, textX, b.y - scroll, math.min(textW, ui.buttonWidth(label, 80)), i == focus)
    end
    ui.text(item.description, textX, detail.descriptionY - scroll, textW, 14, false, ui.colors.text)
    local y = detail.dataY - scroll
    for _, d in ipairs(dataRows()) do
        ui.text(d.label, textX, y, 150, 12, true, ui.colors.grey, 0, 1)
        local value = tonumber(d.value) or 0
        local max = tonumber(d.max) or 1
        if d.type == "bars" then
            local barW = math.max(1, (150 - 3 * (max - 1)) // max)
            for i = 1, max do
                ui.rect(textX + (i - 1) * (barW + 3), y + 20, barW, 8, i <= value and ui.colors.accent or ui.colors.darkGrey)
            end
            ui.text(value .. "/" .. max .. (d.unit or ""), textX + 156, y + 14, 50, 14, true, ui.colors.white, 1)
        else
            ui.rect(textX, y + 20, 150, 8, ui.colors.darkGrey)
            ui.rect(textX, y + 20, math.floor(150 * math.min(1, value / math.max(1, max))), 8, ui.colors.accent)
            ui.text(d.override or (value .. (d.unit or "")), textX + 156, y + 14, 50, 14, true, ui.colors.white, 1)
        end
        y = y + 40
    end
    ui.clip()
end

function detail.clean()
    Global.requestAudioStop(true, true)
    buttons = {}
    playing = nil
end

return detail
