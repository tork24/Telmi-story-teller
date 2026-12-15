-- Flam "thread": conversation between characters. The Flam lines are read automatically,
-- the player's lines ("playable" characters) are read aloud by the child, then OK goes on.
-- LEFT/RIGHT scroll the conversation.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local characters = {}
local lines = {}
local exitCb = nil
local pos = 0
local scroll = 0
local manualScroll = false
local waitingPlayer = false

local headerColors = {
    { 0xF8, 0xD6, 0x51 }, { 0xDA, 0x9D, 0xFF }, { 0x84, 0xE3, 0xFC }, { 0xFF, 0x99, 0x3A },
    { 0x6C, 0xD8, 0x6B }, { 0xD0, 0xAC, 0x8A }, { 0x78, 0x8D, 0xFF }, { 0xFF, 0x54, 0x68 }
}

local TEXT_X = 60
local TEXT_W = 236
local HEADER_H = 26

local function layout()
    local y = 8
    for i = 1, math.max(pos, 0) do
        local line = lines[i]
        line.y = y
        line.h = HEADER_H + ui.textHeight(line.text, TEXT_W, 16, true)
        y = y + line.h + 16
    end
    return y
end

local function followCurrent()
    manualScroll = false
    local contentH = layout()
    local line = lines[pos]
    if line == nil then
        return
    end
    -- show the beginning of the current line, as low as possible on the screen
    scroll = math.max(0, math.min(line.y - 8, contentH - ui.H))
end

local nextLine

local function lineRead(audioState)
    if audioState == "stop" then
        nextLine()
    end
end

nextLine = function()
    if pos >= #lines then
        if exitCb ~= nil then
            exitCb()
        end
        return
    end
    pos = pos + 1
    local line = lines[pos]
    local character = characters[line.id] or {}
    followCurrent()
    if character.playable == true then
        waitingPlayer = true
    else
        waitingPlayer = false
        Global.requestAudioPlay({ path = line.audio, priority = true, AFCb = lineRead })
    end
    RT.invalidate()
end

function M.create(args)
    characters = args.characters or {}
    lines = args.lines or {}
    exitCb = args.exitCb
    pos = 0
    nextLine()
end

function M.key(key)
    if key == "ok" then
        if waitingPlayer then
            nextLine()
        elseif manualScroll then
            followCurrent()
            RT.invalidate()
        end
        return true
    elseif key == "left" or key == "right" then
        local contentH = layout()
        manualScroll = true
        if key == "left" then
            scroll = math.max(0, scroll - 72)
        else
            scroll = math.max(0, math.min(contentH - ui.H, scroll + 72))
        end
        RT.invalidate()
        return true
    end
    return false
end

function M.render()
    layout()
    for i = 1, pos do
        local line = lines[i]
        local y = line.y - scroll
        if y + line.h >= 0 and y <= ui.H then
            local current = i == pos
            local character = characters[line.id] or {}
            local alpha = current and 255 or 100
            if character.image ~= nil then
                ui.image(character.image, 4, y, nil, nil, alpha)
            end
            local icon = character.playable and "script/player_icon.lif" or "script/flam_icon.lif"
            ui.image(icon, TEXT_X, y, nil, nil, alpha)
            local color = headerColors[((line.id or 1) - 1) % #headerColors + 1]
            ui.text(character.name, 100, y + 2, 200, 16, true, color, 0, 1, current and 255 or 180)
            ui.text(line.text, TEXT_X, y + HEADER_H, TEXT_W, 16, true,
                    current and ui.colors.white or { 0x5F, 0x67, 0x69 })
        end
    end
    if waitingPlayer then
        -- the child reads the line: OK to go on
        local label = "OK"
        local w = ui.buttonWidth(label, 50)
        ui.button(label, ui.W - 8 - w, ui.H - 8 - ui.BUTTON_H, w, true)
    end
end

function M.clean()
    Global.requestAudioStop(true, true)
    exitCb = nil
end

return M
