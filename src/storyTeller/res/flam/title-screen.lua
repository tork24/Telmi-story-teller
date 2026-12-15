-- Flam "title-screen": full screen image (fade in), audio, fade out, then callback.
-- OK skips the audio.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local args = nil
local duration = 1000
local fadeFrom, fadeTo, fadeStart = 0, 255, nil
local alpha = 0
local timer = nil
local playing = false

local function fade(from, to)
    fadeFrom, fadeTo, fadeStart = from, to, host.now()
end

local function leave()
    if timer ~= nil then
        timer:del()
        timer = nil
    end
    local cb = args and args.cb
    if cb ~= nil then
        cb()
    end
end

function M.audioFeedback(audioState)
    if audioState == "stop" and playing then
        playing = false
        fade(alpha, 0)
        timer = RT.after(duration, leave)
    end
end

local function playAudio()
    timer = nil
    playing = true
    Global.requestAudioPlay({ path = args.audio_path, AFCb = M.audioFeedback, priority = true })
end

function M.create(a)
    args = a
    if a.anim_duration ~= nil then
        duration = a.anim_duration
    end
    alpha = 0
    if a.audio_path ~= nil then
        fade(0, 255)
        timer = RT.after(duration, playAudio)
    else
        alpha = 255
    end
    RT.invalidate()
end

function M.update(now)
    if fadeStart ~= nil then
        local t = duration > 0 and (now - fadeStart) / duration or 1
        if t >= 1 then
            alpha = fadeTo
            fadeStart = nil
        else
            alpha = math.floor(fadeFrom + (fadeTo - fadeFrom) * t)
        end
        RT.invalidate()
    end
end

function M.key(key)
    if key == "ok" and playing then
        Global.requestAudioStop(true)
        return true
    end
    return false
end

function M.render()
    if args.image_path ~= nil then
        local w, h = ui.imageSize(args.image_path)
        if w ~= nil then
            ui.image(args.image_path, (ui.W - w) / 2, (ui.H - h) / 2, w, h, alpha)
        end
    end
end

function M.clean()
    if timer ~= nil then
        timer:del()
        timer = nil
    end
    args = nil
end

return M
