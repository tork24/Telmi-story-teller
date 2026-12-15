-- Flam "composer": scene made of positioned images, LEFT/RIGHT select an interactive one, OK clicks it.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local objects = {}
local interactive = {}
local selector = 1
local enabled = false

local function updateSelected()
    local o = interactive[selector]
    if o ~= nil then
        Global.requestAudioPlay({ path = o.audio, priority = true })
    end
    RT.invalidate()
end

local function introCb(audioState)
    if audioState == "stop" and not enabled then
        enabled = true
        updateSelected()
    end
end

function M.create(args)
    for _, o in ipairs(args.objects or {}) do
        if o.show ~= false then
            objects[#objects + 1] = o
            if o.imgSelected ~= nil then
                interactive[#interactive + 1] = o
            end
        end
    end
    if args.audioIntro ~= nil then
        Global.requestAudioPlay({ path = args.audioIntro, priority = true, AFCb = introCb })
    else
        enabled = true
        updateSelected()
    end
    RT.invalidate()
end

function M.key(key)
    if #interactive == 0 or not enabled then
        return false
    end
    if key == "left" then
        selector = selector == 1 and #interactive or selector - 1
        updateSelected()
    elseif key == "right" then
        selector = selector >= #interactive and 1 or selector + 1
        updateSelected()
    elseif key == "ok" then
        local o = interactive[selector]
        if o ~= nil and o.cb ~= nil then
            o.cb()
        end
    else
        return false
    end
    return true
end

function M.render()
    local sel = enabled and interactive[selector] or nil
    for _, o in ipairs(objects) do
        local img = o.img
        if o == sel and o.imgSelected ~= nil then
            img = o.imgSelected
        end
        ui.image(img, o.x or 0, o.y or 0)
    end
    if sel ~= nil and sel.label ~= nil then
        local h = ui.textHeight(sel.label, 296, 16, true)
        ui.rect(12, ui.H - 4 - h - 4, 296, h + 4, ui.colors.black)
        ui.text(sel.label, 12, ui.H - 4 - h - 2, 296, 16, true, ui.colors.text, 1)
    end
end

function M.clean()
    Global.requestAudioStop(true, true)
    objects, interactive = {}, {}
end

return M
