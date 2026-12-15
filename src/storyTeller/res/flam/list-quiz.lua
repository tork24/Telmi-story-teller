-- Flam "list-quiz": list of checkboxes, then a validation button.
-- checkbox: 0 = unchecked disabled, 1 = checked disabled, 2 = unchecked, 3 = checked.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local args = nil
local items = {} -- 1 = title, then the entries, then the validation button
local entries = {}
local selected = {}
local maxAnswer = 5
local minAnswer = 0
local freeSelection = false
local focus = 1
local scroll = 0

local BAR_H = 40
local LABEL_X = 44
local LABEL_W = 176

local function selectedCount()
    return #selected
end

local function validationEnabled()
    return selectedCount() >= minAnswer
end

local function canSelect(entry)
    if not entry.checkable then
        return false
    end
    return selectedCount() < maxAnswer or entry.checked
end

local function layout()
    local y = 8
    for _, item in ipairs(items) do
        if item.kind ~= "button" then
            item.y = y
            if item.kind == "title" then
                item.h = ui.textHeight(args.title.text, 288, 16, true) + ui.textHeight(args.title.subtitle, 288, 12, false) + 8
            else
                item.h = math.max(40, ui.textHeight(item.entry.label, LABEL_W, 16, true) + 8)
            end
            y = y + item.h + 8
        end
    end
    return y
end

local function playFocus()
    local item = items[focus]
    local path = nil
    if item.kind == "title" then
        path = args.title.audioFocusTitle
    elseif item.kind == "entry" then
        path = item.entry.audioFocus
    else
        path = args.validation and args.validation.audioFocus
    end
    if path ~= nil then
        Global.requestAudioPlay({ path = path, priority = true })
    elseif item.kind == "button" then
        Global.requestAudioStop(true, true)
    end
end

local function setFocus(index)
    if items[index] == nil then
        return
    end
    if items[index].kind == "button" and not validationEnabled() then
        return
    end
    focus = index
    local item = items[focus]
    if item.kind ~= "button" then
        layout()
        scroll = ui.scrollTo(scroll, item.y, item.y + item.h, ui.H - BAR_H)
    end
    playFocus()
    RT.invalidate()
end

local function computeResults()
    if selectedCount() < minAnswer then
        return
    end
    if args.outputTab ~= nil then
        for k in pairs(args.outputTab) do
            args.outputTab[k] = nil
        end
        for _, entry in ipairs(entries) do
            table.insert(args.outputTab, { label = entry.label, value = entry.checked })
        end
    end
    for _, out in ipairs(args.answers or {}) do
        local match = true
        for i, entry in ipairs(entries) do
            if out.data[i] ~= entry.checked then
                match = false
                break
            end
        end
        if match then
            return out.cb()
        end
    end
    if args.defaultOutput ~= nil then
        args.defaultOutput()
    end
end

local function toggle(entry)
    if not canSelect(entry) then
        return
    end
    entry.checked = not entry.checked
    if entry.checked then
        table.insert(selected, entry)
    else
        for i, s in ipairs(selected) do
            if s == entry then
                table.remove(selected, i)
                break
            end
        end
    end
end

function M.create(a)
    args = a
    if a.MaximumAnswerAmount ~= nil then
        maxAnswer = a.MaximumAnswerAmount
    else
        maxAnswer = 5
        freeSelection = true
    end
    minAnswer = a.minimumAnswerAmount or 0
    items[#items + 1] = { kind = "title" }
    for i, c in ipairs(a.choices or {}) do
        local entry = {
            label = c.label,
            img = c.img,
            audioFocus = c.audioFocus,
            order = i,
            checkable = c.checkbox == 2 or c.checkbox == 3,
            checked = c.checkbox == 1 or c.checkbox == 3
        }
        entries[#entries + 1] = entry
        items[#items + 1] = { kind = "entry", entry = entry }
    end
    items[#items + 1] = { kind = "button" }
    focus = 1
    Global.requestAudioPlay({ path = a.title.audioFocusTitle, priority = true })
    RT.invalidate()
end

function M.key(key)
    if key == "left" then
        setFocus(focus - 1)
    elseif key == "right" then
        setFocus(focus + 1)
    elseif key == "ok" then
        local item = items[focus]
        if item.kind == "title" then
            setFocus(2)
        elseif item.kind == "entry" then
            toggle(item.entry)
            RT.invalidate()
        else
            computeResults()
        end
    else
        return false
    end
    return true
end

function M.render()
    layout()
    ui.clip(0, 0, ui.W, ui.H - BAR_H)
    for i, item in ipairs(items) do
        if item.kind ~= "button" then
            local y = item.y - scroll
            local focused = i == focus
            if item.kind == "title" then
                local h = ui.text(args.title.text, 16, y, 288, 16, true, ui.colors.white)
                ui.text(args.title.subtitle, 16, y + h + 2, 288, 12, false, ui.colors.grey)
                if focused then
                    ui.rect(4, y, 4, item.h - 8, ui.colors.accent)
                end
            else
                local entry = item.entry
                local enabled = canSelect(entry)
                if focused then
                    ui.rect(4, y - 2, 312, item.h + 4, enabled and ui.colors.darkGrey or ui.colors.panel)
                end
                local box
                if entry.checkable then
                    box = entry.checked and "script/check.lif" or "script/uncheck.lif"
                else
                    box = entry.checked and "script/checkDisabled.lif" or "script/uncheckDisabled.lif"
                end
                ui.image(box, 16, y + (item.h - 16) / 2)
                local color = ui.colors.white
                if not entry.checkable or not enabled then
                    color = ui.colors.dim
                elseif entry.checked then
                    color = ui.colors.accent
                end
                ui.text(entry.label, LABEL_X, y + 4, LABEL_W, 16, true, color)
                if entry.img ~= nil then
                    local w, h = ui.imageSize(entry.img)
                    if w ~= nil then
                        local zoom = math.min(1, (item.h - 4) / h, 80 / w)
                        ui.image(entry.img, ui.W - 16 - w * zoom, y + (item.h - h * zoom) / 2, w * zoom, h * zoom,
                                enabled and 255 or 120)
                    end
                end
            end
        end
    end
    ui.clip()

    -- bottom bar: selected answers and validation button
    local barY = ui.H - BAR_H
    ui.rect(0, barY, ui.W, BAR_H, ui.colors.black)
    local slots = freeSelection and math.min(#entries, 5) or maxAnswer
    for i = 1, slots do
        local x = 12 + (i - 1) * 34
        local s = selected[i]
        local w, h = nil, nil
        if s ~= nil and s.img ~= nil then
            w, h = ui.imageSize(s.img)
        end
        if w ~= nil then
            local zoom = math.min(30 / w, 30 / h)
            ui.image(s.img, x + (30 - w * zoom) / 2, barY + 5 + (30 - h * zoom) / 2, w * zoom, h * zoom)
        else
            ui.rect(x, barY + 5, 30, 30, ui.colors.panel)
        end
    end
    local label = args.validation and args.validation.text or "Valider"
    local w = ui.buttonWidth(label, 90)
    ui.button(label, ui.W - 8 - w, barY + 7, w, items[focus].kind == "button", not validationEnabled())
end

function M.clean()
    Global.requestAudioStop()
    items, entries, selected = {}, {}, {}
end

return M
