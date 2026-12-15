-- Flam "audio-player" (1_0_0): plays a narration with a cover, a background and a foreground.
-- Large view while listening, mini view with a progress bar while seeking / paused.
-- Telmi buttons: LEFT/RIGHT seek (faster when repeated), A or START pause/resume.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
M.allowScreenOff = true

local args = nil
local exitCallback = nil
local ignoreSeek = false
local images = {}
local largeView = true
local paused = false
local started = false
local seeking = false
local seekValue = 0
local seekSpeed = 0
local lastSeekDirection = nil
local sliderValue = 0
local duration = 0
local inactivityTimer = nil

local SEEK_STEP = 5

local function visited()
    if state ~= nil and state.visited_funs ~= nil and state.current_fun ~= nil then
        return state.visited_funs[state.current_fun]
    end
    return nil
end

local function showLarge()
    if not largeView then
        largeView = true
        RT.invalidate()
    end
end

local function showMini()
    if largeView then
        largeView = false
        RT.invalidate()
    end
end

local function inactivityCb()
    if not paused then
        showLarge()
    end
    if seeking then
        audio.seek(seekValue)
        seekValue = 0
        seeking = false
        RT.invalidate()
    end
end

function M.audioFeedback(audioState, seconds)
    local d = audio.duration()
    if d ~= nil and d > 0 then
        duration = d
    end

    if not started then
        started = true
        if not ignoreSeek then
            local v = visited()
            if v ~= nil and v.seekposition ~= nil then
                audio.seek(v.seekposition)
            end
        end
    end
    if not ignoreSeek then
        local v = visited()
        if v ~= nil then
            v.seekposition = seconds
        end
    end

    if not seeking then
        sliderValue = seconds
    end

    if audioState == "pause" then
        paused = true
        showMini()
    else
        paused = false
    end
    if not largeView then
        RT.invalidate()
    end

    if audioState == "stop" then
        local v = visited()
        if v ~= nil then
            v.seekposition = nil
        end
        if exitCallback ~= nil then
            exitCallback()
        end
    end
end

function M.key(key)
    if not started then
        return false
    end
    if key == "ok" or key == "pause" then
        audio.pause_resume()
        return true
    end
    if key ~= "left" and key ~= "right" then
        return false
    end
    local wasSeeking = seeking
    showMini()
    if wasSeeking and lastSeekDirection == key then
        seekSpeed = seekSpeed + SEEK_STEP
    else
        seekSpeed = SEEK_STEP
    end
    if not seeking then
        seekValue = sliderValue
    end
    if key == "right" then
        seekValue = seekValue + seekSpeed
    else
        seekValue = seekValue - seekSpeed
    end
    if duration > 0 then
        seekValue = math.min(seekValue, math.max(0, duration - 1))
    end
    seekValue = math.max(0, seekValue)
    seeking = true
    lastSeekDirection = key
    if inactivityTimer ~= nil then
        inactivityTimer:reset()
    end
    RT.invalidate()
    return true
end

function M.render()
    local cover = images.cover
    if largeView then
        ui.image(images.background, 0, 0, ui.W, ui.H)
        local w = ui.imageSize(cover)
        if w ~= nil then
            ui.image(cover, (ui.W - w) / 2, 8)
        end
        ui.image(images.foreground, 0, 0, ui.W, ui.H)
        ui.text(args.song_name, 12, 175, 296, 20, true, ui.colors.white, 1, 1)
    else
        local w, h = ui.imageSize(cover)
        if w ~= nil then
            ui.imageCentered(cover, ui.W / 2, 8 + h / 2, 207 / 256)
        end
        ui.text(args.song_name, 12, 148, 296, 16, true, ui.colors.white, 1, 1)
        local value = seeking and seekValue or sliderValue
        local percent = duration > 0 and value * 100 / duration or 0
        ui.progress(53, 181, 214, percent, { 144, 137, 119 }, { 250, 249, 248 })
        local knobX = 53 + math.floor(214 * math.min(100, percent) / 100)
        ui.rect(knobX - 5, 178, 10, 10, ui.colors.accent)
        ui.text(ui.formatTime(value), 8, 176, 42, 12, false, ui.colors.text, 2)
        if duration > 0 then
            ui.text(ui.formatTime(duration), 272, 176, 44, 12, false, ui.colors.text)
        end
    end
end

function M.create(a)
    args = a
    exitCallback = a.callback
    ignoreSeek = a.ignoreSeek == true
    images.cover = a.image_path or Global.apDefaultCover
    images.background = a.image_background_path or Global.apDefaultBGCover
    images.foreground = a.image_foreground_path or Global.apDefaultFGCover
    if a.audio_path ~= nil then
        inactivityTimer = RT.timer(inactivityCb, 1000, -1)
        Global.requestAudioPlay({ path = a.audio_path, AFCb = M.audioFeedback, priority = true })
        showLarge()
    end
    RT.invalidate()
end

function M.clean()
    Global.requestAudioStop(true, true)
    if inactivityTimer ~= nil then
        inactivityTimer:del()
        inactivityTimer = nil
    end
    exitCallback = nil
end

return M
