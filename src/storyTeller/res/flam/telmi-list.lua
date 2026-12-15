-- Telmi OS : vertical list of choices with an illustration (Flam "list-choice" and "note").
-- Each call creates a new instance.
-- options.filter: like the Flam "list-choice", skip the entries without a string label / img / audio,
-- and without a callback function (except for the stories whose list-choice accepts it, e.g. Harry Potter).
-- The title scrolls with the list (the "note" titles can be long): LEFT on the first entry scrolls up.

local RT = FLAM
local ui = require("telmi-ui")

local LABEL_X = 44
local LABEL_W = 150
local ROW_GAP = 16
local IMG_X = 204
local IMG_Y = 92
local TITLE_X = 16
local TITLE_W = 290

-- the list-choice of some stories (Harry Potter) accepts the entries without callback
local allowNilCallback = nil
local function storyAllowsNilCallback()
    if allowNilCallback == nil then
        allowNilCallback = false
        local f = io.open(FLAM_STORY .. "flam/script/list-choice_1_0_0.lua", "rb")
        if f ~= nil then
            local content = f:read("a")
            f:close()
            allowNilCallback = content:find("if%s*%(%s*entryCallback%s*%)") ~= nil
        end
    end
    return allowNilCallback
end

return function(options)
    options = options or {}
    local M = {}
    local entries = {}
    local title = nil
    local enabled = false
    local focus = nil
    local forcePlay = true
    local scroll = 0
    local titleAudioPlaying = false

    -- positions in the scrolling content
    local function layout()
        local y = 16
        if title ~= nil then
            y = y + ui.textHeight(title, TITLE_W, 12, true) + 16
        end
        for _, e in ipairs(entries) do
            e.h = ui.textHeight(e.label, LABEL_W, 18, true)
            if e.slider ~= nil then
                e.h = e.h + 22
            end
            e.y = y
            y = y + e.h + ROW_GAP
        end
        return y
    end

    local function setFocus(index)
        if index == nil or entries[index] == nil then
            return
        end
        focus = index
        layout()
        local e = entries[focus]
        scroll = ui.scrollTo(scroll, e.y, e.y + e.h, ui.H)
        if e.audio ~= nil then
            Global.requestAudioPlay({ path = e.audio, priority = forcePlay })
        end
        RT.invalidate()
    end

    local function enableSelection()
        enabled = true
        titleAudioPlaying = false
        if #entries > 0 then
            setFocus(1)
        end
    end

    function M.audioFeedback(audioState)
        if audioState == "stop" and not enabled then
            enableSelection()
        end
    end

    local function isValid(v)
        if not options.filter then
            return type(v.label) == "string"
        end
        return type(v.label) == "string" and type(v.img) == "string" and type(v.audio) == "string"
                and (type(v.cb) == "function" or (v.cb == nil and storyAllowsNilCallback()))
    end

    function M.create(args)
        title = args.title
        if args.forcePlay ~= nil then
            forcePlay = args.forcePlay
        end
        -- as the Flam: the shown entries are counted before the validity filter
        local nbEntry = 0
        local lastCb = nil
        for _, v in ipairs(args.choices or {}) do
            if v.show ~= false then
                nbEntry = nbEntry + 1
                lastCb = v.cb
                if isValid(v) then
                    entries[#entries + 1] = {
                        label = v.label,
                        img = v.img,
                        audio = v.audio,
                        cb = v.cb,
                        slider = type(v.slider) == "table" and v.slider or nil
                    }
                end
            end
        end

        if nbEntry == 1 and lastCb ~= nil and args.skipIfLastChoice == true then
            return lastCb()
        end
        if args.exitCb ~= nil and nbEntry == 0 then
            return args.exitCb()
        end

        if args.title_audio ~= nil then
            titleAudioPlaying = true
            Global.requestAudioPlay({ path = args.title_audio, AFCb = M.audioFeedback, priority = true })
        else
            enableSelection()
        end
        RT.invalidate()
    end

    local function scrollBy(delta)
        local contentH = layout()
        scroll = math.max(0, math.min(math.max(0, contentH - ui.H), scroll + delta))
        RT.invalidate()
    end

    function M.key(key)
        if not enabled then
            -- OK during the question: skip it
            if key == "ok" and titleAudioPlaying then
                Global.requestAudioStop(true)
                return true
            end
            -- read the title while the question is played
            if key == "left" then
                scrollBy(-60)
                return true
            elseif key == "right" then
                scrollBy(60)
                return true
            end
            return false
        end
        if key == "left" then
            if focus ~= nil and focus > 1 then
                setFocus(focus - 1)
            else
                scrollBy(-60)
            end
        elseif key == "right" then
            if focus ~= nil and focus < #entries then
                setFocus(focus + 1)
            elseif focus ~= nil then
                setFocus(focus)
            end
        elseif key == "ok" then
            local e = entries[focus]
            if e ~= nil and type(e.cb) == "function" then
                e.cb()
            end
        else
            return false
        end
        return true
    end

    function M.render()
        layout()
        local focused = entries[focus]
        if focused ~= nil and focused.img ~= nil then
            ui.image(focused.img, IMG_X, IMG_Y, 116, 120)
        end
        if title ~= nil then
            ui.text(title, TITLE_X, 16 - scroll, TITLE_W, 12, true, ui.colors.white)
        end
        ui.clip(0, 0, IMG_X - 4, ui.H)
        for i, e in ipairs(entries) do
            local y = e.y - scroll
            if y + e.h >= 0 and y <= ui.H then
                local color = ui.colors.dim
                if not enabled then
                    color = ui.colors.grey
                elseif i == focus then
                    color = ui.colors.white
                end
                local labelH = ui.text(e.label, LABEL_X, y, LABEL_W, 18, true, color)
                if e.slider ~= nil then
                    local value = tonumber(e.slider.percentage_value) or 0
                    ui.progress(LABEL_X, y + labelH + 9, 65, value, ui.colors.grey, ui.colors.accent)
                    ui.text(math.floor(value) .. "%", LABEL_X + 77, y + labelH + 2, 60, 12, true, ui.colors.text)
                end
                if enabled and i == focus then
                    ui.arrow(12, y + 3)
                end
            end
        end
        ui.clip()
    end

    function M.clean()
        Global.requestAudioStop()
        entries = {}
    end

    return M
end
