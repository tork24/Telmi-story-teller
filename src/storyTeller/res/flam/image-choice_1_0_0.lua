-- Flam "image-choice" (1_0_0): one full screen image per answer, LEFT/RIGHT to browse, OK to choose.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local answers = {}
local iterator = 1
local titleImage = nil
local titlePhase = false

local function playCurrent(priority)
    local answer = answers[iterator]
    if priority == nil then
        priority = true
        if answer.priority ~= nil then
            priority = answer.priority
        end
    end
    Global.requestAudioPlay({ path = answer.audio, priority = priority })
end

local function displayAnswers()
    titlePhase = false
    Global.requestAudioPlay({ path = answers[iterator].audio })
    RT.invalidate()
end

function M.audioFeedback(audioState)
    if audioState == "stop" and titlePhase then
        displayAnswers()
    end
end

function M.create(args)
    local lastCb = nil
    for _, v in ipairs(args.choices or {}) do
        if v.show ~= false then
            answers[#answers + 1] = v
            lastCb = v.cb
        end
    end

    if #answers == 0 then
        if args.exitCb ~= nil then
            return args.exitCb()
        end
        return
    elseif #answers == 1 and lastCb ~= nil and args.skipIfLastChoice == true then
        return lastCb()
    end

    titleImage = args.title_image
    if args.title_audio ~= nil then
        titlePhase = true
        Global.requestAudioPlay({ path = args.title_audio, AFCb = M.audioFeedback })
    else
        displayAnswers()
    end
    RT.invalidate()
end

function M.key(key)
    if #answers == 0 then
        return false
    end
    if key == "left" or key == "right" then
        if not titlePhase then
            if key == "left" then
                iterator = iterator - 1
                if iterator < 1 then
                    iterator = #answers
                end
            else
                iterator = iterator + 1
                if iterator > #answers then
                    iterator = 1
                end
            end
        end
        titlePhase = false
        playCurrent()
        RT.invalidate()
        return true
    elseif key == "ok" then
        if titlePhase then
            -- OK during the question: skip it
            Global.requestAudioStop(true)
            return true
        end
        local answer = answers[iterator]
        if answer ~= nil and type(answer.cb) == "function" then
            answer.cb()
        end
        return true
    end
    return false
end

function M.render()
    local img = titlePhase and titleImage or nil
    if img == nil then
        img = answers[iterator] and answers[iterator].img
    end
    if img ~= nil then
        local w = ui.imageSize(img)
        if w ~= nil then
            ui.clip(0, 0, ui.W, ui.H)
            ui.image(img, (ui.W - w) / 2, 0)
            ui.clip()
        end
    end
    if titlePhase then
        return
    end
    local answer = answers[iterator]
    if answer ~= nil and answer.label ~= nil and answer.label ~= "" then
        local h = ui.textHeight(answer.label, 280, 16, true)
        local w = math.min(296, ui.textWidth(answer.label, 16, true) + 16)
        local y = ui.H - 4 - h - 8
        ui.rect((ui.W - w) / 2, y, w, h + 8, ui.colors.black)
        ui.text(answer.label, (ui.W - 280) / 2, y + 4, 280, 16, true, ui.colors.text, 1)
    end
    if #answers > 1 then
        -- position indicator
        local dotsW = #answers * 10
        local x = (ui.W - dotsW) / 2
        for i = 1, #answers do
            ui.rect(x + (i - 1) * 10 + 2, 4, 6, 6, i == iterator and ui.colors.accent or ui.colors.grey, 200)
        end
    end
end

function M.clean()
    Global.requestAudioStop(true, true)
    answers = {}
end

return M
