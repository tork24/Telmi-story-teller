-- Flam "dialog-interactive": scene (background, left and right characters) with
-- answers at the bottom, or timed steps synchronized with the audio.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local args = nil
local base = {}       -- base images of the scene
local current = {}    -- displayed images
local baseState = { backgroundState = true, leftContentState = true, rightContentState = true }
local currentState = {}
local answers = {}
local focus = 1
local steps = nil
local resources = {}
local stepIndex = 1
local elapsed = 0
local lastTick = nil
local stepTimer = nil
local answersH = math.floor(212 * .37)

local function applyScene(scene, stateOverride)
    current.background = scene.background or base.background
    current.left = scene.left or base.left
    current.right = scene.right or base.right
    currentState = {}
    for k, v in pairs(baseState) do
        currentState[k] = v
    end
    if stateOverride ~= nil then
        for k, v in pairs(stateOverride) do
            currentState[k] = v
        end
    end
    RT.invalidate()
end

local function focusAnswer(index)
    local a = answers[index]
    if a == nil then
        return
    end
    focus = index
    Global.requestAudioPlay({ path = a.audio, priority = true })
    applyScene({ background = a.scene.background, left = a.scene.leftContent, right = a.scene.rightContent }, {
        backgroundState = a.scene.backgroundState,
        leftContentState = a.scene.leftContentState,
        rightContentState = a.scene.rightContentState
    })
end

local function stepTick()
    local now = host.now()
    if audio.get_status() == "play" and lastTick ~= nil then
        elapsed = elapsed + (now - lastTick) / 1000
    end
    lastTick = now
    local last = nil
    while stepIndex <= #steps and steps[stepIndex].timeCode < elapsed do
        last = steps[stepIndex]
        stepIndex = stepIndex + 1
    end
    if last ~= nil then
        local scene = last.scene or {}
        applyScene({
            background = scene.backRessource and resources[scene.backRessource] or scene.background,
            left = scene.leftRessource and resources[scene.leftRessource] or scene.leftContent,
            right = scene.rightRessource and resources[scene.rightRessource] or scene.rightContent
        }, {
            backgroundState = scene.backgroundState,
            leftContentState = scene.leftContentState,
            rightContentState = scene.rightContentState
        })
    end
end

local function audioCallback(audioState)
    if audioState == "stop" then
        if args.scene.cb ~= nil then
            args.scene.cb()
        end
    elseif steps ~= nil and stepTimer == nil then
        lastTick = host.now()
        stepTimer = RT.timer(stepTick, 100, -1)
    end
end

function M.create(a)
    args = a
    local scene = a.scene or {}
    args.scene = scene
    base.background = scene.background
    base.left = scene.leftContent
    base.right = scene.rightContent
    for _, k in ipairs({ "backgroundState", "leftContentState", "rightContentState" }) do
        if scene[k] ~= nil then
            baseState[k] = scene[k]
        end
    end
    applyScene({})

    local nbEntry = -1
    if a.answers ~= nil then
        nbEntry = 0
        for _, v in pairs(a.answers) do
            if v.show == nil or v.show == true then
                v.scene = v.scene or {}
                answers[#answers + 1] = v
                nbEntry = nbEntry + 1
            end
        end
    elseif a.steps ~= nil then
        for i, r in pairs(a.ressources or {}) do
            resources[i] = r.path
        end
        steps = {}
        for _, s in pairs(a.steps) do
            steps[#steps + 1] = s
        end
        table.sort(steps, function(x, y)
            return (x.timeCode or 0) < (y.timeCode or 0)
        end)
    end

    if scene.audio ~= nil then
        Global.requestAudioPlay({ path = scene.audio, AFCb = audioCallback, priority = true })
    end
    if #answers > 0 then
        focus = 1
        if scene.audio == nil then
            focusAnswer(1)
        end
    end
    if nbEntry == 0 and a.exitcb ~= nil then
        return a.exitcb()
    end
    RT.invalidate()
end

function M.key(key)
    if #answers == 0 then
        return false
    end
    if key == "left" then
        focusAnswer(math.max(1, focus - 1))
    elseif key == "right" then
        focusAnswer(math.min(#answers, focus + 1))
    elseif key == "ok" then
        local a = answers[focus]
        if a ~= nil and a.cb ~= nil then
            a.cb()
        end
    else
        return false
    end
    return true
end

local function drawContent(img, state, align)
    if img == nil then
        return
    end
    local w, h = ui.imageSize(img)
    if w == nil then
        return
    end
    local x = (ui.W - w) / 2
    if align == "left" then
        x = 0
    elseif align == "right" then
        x = ui.W - w
    end
    ui.image(img, x, (ui.H - h) / 2, nil, nil, state == false and 100 or 255)
end

function M.render()
    drawContent(current.background, currentState.backgroundState, "center")
    drawContent(current.left, currentState.leftContentState, "left")
    drawContent(current.right, currentState.rightContentState, "right")
    if #answers > 0 then
        local top = ui.H - answersH
        -- current answer, with the previous / next ones around
        local a = answers[focus]
        local y = top + (answersH - 60) / 2
        ui.rect(16, y, 288, 60, { 0x20, 0x20, 0x20 })
        ui.text(a.label, 16 + 24, y + 8, 220, 14, true, ui.colors.white, 0, 3)
        if a.image ~= nil then
            local w, h = ui.imageSize(a.image)
            if w ~= nil then
                ui.image(a.image, 16 + 288 - 10 - w, y + (60 - h) / 2)
            end
        end
        if focus > 1 then
            ui.rect(6, y + 6, 6, 6, ui.colors.accent)
        end
        if focus < #answers then
            ui.rect(6, y + 48, 6, 6, ui.colors.accent)
        end
    end
end

function M.clean()
    Global.requestAudioStop(true, true)
    if stepTimer ~= nil then
        stepTimer:del()
        stepTimer = nil
    end
    answers = {}
end

return M
