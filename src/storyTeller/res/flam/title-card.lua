-- Flam "title-card": title, subtitle and illustration while the title audio plays.
-- OK skips the audio.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local args = nil
local started = false
local callback = nil

function M.audioFeedback(audioState)
    started = true
    if audioState == "stop" and callback ~= nil then
        callback()
    end
end

function M.display(a)
    args = a
    callback = a.cb
    Global.requestAudioPlay({ path = a.audio, AFCb = M.audioFeedback })
    RT.invalidate()
end

M.create = M.display

function M.key(key)
    if key == "ok" and started then
        Global.requestAudioStop(true)
        return true
    end
    return false
end

function M.render()
    local width = 180
    local subtitleH = ui.textHeight(args.subtitle, width, 14, false)
    local titleH = ui.textHeight(args.title, width, 22, true)
    local y = math.max(8, (ui.H - subtitleH - 8 - titleH) / 2)
    ui.text(args.subtitle, 16, y, width, 14, false, ui.colors.grey)
    ui.text(args.title, 16, y + subtitleH + 8, width, 22, true, ui.colors.white)
    if args.img ~= nil then
        ui.image(args.img, ui.W - 116, 92)
    end
end

function M.clean()
    callback = nil
end

return M
