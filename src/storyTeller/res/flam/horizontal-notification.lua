-- Flam "horizontal-notification": centered image (optionally animated), texts and a button.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local args = nil
local cb = nil
local leaving = false
local leaveTimer = nil
local fadeStart, fadeDuration = nil, 200
local alpha = 255
local animStart = host.now()

local function audioFeedback(audioState)
    if audioState == "stop" and cb ~= nil then
        cb()
    end
end

function M.create(a)
    args = a
    cb = a.cb
    animStart = host.now()
    if a.audio ~= nil then
        Global.requestAudioPlay({ path = a.audio, priority = true })
    end
    RT.invalidate()
end

function M.update(now)
    if fadeStart ~= nil then
        local t = (now - fadeStart) / math.max(1, fadeDuration)
        alpha = math.max(0, math.floor(255 * (1 - t)))
        if t >= 1 then
            fadeStart = nil
        end
        RT.invalidate()
    elseif args ~= nil and args.image ~= nil and (args.anim == 1 or args.anim == 2) then
        -- animations: refresh at ~12 fps
        if now - animStart >= 80 then
            animStart = now
            RT.invalidate()
        end
    end
end

function M.key(key)
    if key ~= "ok" then
        return false
    end
    if leaving then
        return true
    end
    leaving = true
    fadeDuration = args.audioOutDuration or 200
    fadeStart = host.now()
    if args.audioButton ~= nil then
        Global.requestAudioPlay({ path = args.audioButton, AFCb = audioFeedback, priority = true })
    else
        leaveTimer = RT.after(fadeDuration, function()
            leaveTimer = nil
            if cb ~= nil then
                cb()
            end
        end)
    end
    return true
end

function M.render()
    local y = 12
    if args.image ~= nil then
        local w, h = ui.imageSize(args.image)
        if w ~= nil then
            local zoom = 1
            if args.anim == 2 then
                -- pulse
                local t = (host.now() % 1000) / 1000
                zoom = (245 + 10 * (1 - math.abs(2 * t - 1))) / 256
            elseif args.anim == 1 then
                -- small swing instead of the rotation
                local t = (host.now() % 1000) / 1000
                zoom = (250 + 6 * math.sin(t * 2 * math.pi)) / 256
            end
            ui.imageCentered(args.image, ui.W / 2, y + h / 2, zoom, alpha)
            y = y + h + 6
        end
    else
        local textH = ui.textHeight(args.upText, 288, 14, false) + ui.textHeight(args.title, 288, 18, true)
        y = math.max(12, (ui.H - 40 - textH) / 2)
    end
    if args.upText ~= nil then
        y = y + ui.text(args.upText, 16, y, 288, 14, false, ui.colors.grey, 1, 0, alpha) + 2
    end
    ui.text(args.title, 16, y, 288, 18, true, ui.colors.white, 1, 0, alpha)
    if not leaving and args.buttonText ~= nil then
        local w = ui.buttonWidth(args.buttonText, 120)
        ui.button(args.buttonText, (ui.W - w) / 2, ui.H - 10 - ui.BUTTON_H, w, true)
    end
end

function M.clean()
    if leaveTimer ~= nil then
        leaveTimer:del()
        leaveTimer = nil
    end
    cb = nil
end

return M
