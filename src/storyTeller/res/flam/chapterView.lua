-- Flam "chapterView": list of the chapters already listened to, to resume the story from one of them.

local RT = FLAM
local ui = require("telmi-ui")

local M = {}
local entries = {}
local focus = 1
local scroll = 0
local title = "Chapitres écoutés"
local forcePlay = false

local ROW_H = 68
local LIST_TOP = 40

local function setFocus(index)
    if entries[index] == nil then
        return
    end
    focus = index
    local top = (index - 1) * ROW_H
    scroll = ui.scrollTo(scroll, top, top + ROW_H, ui.H - LIST_TOP, 0)
    if entries[index].audio ~= nil then
        Global.requestAudioPlay({ path = entries[index].audio, priority = forcePlay })
    end
    RT.invalidate()
end

local function resume(entry)
    if entry.inventory ~= nil and state.inventory ~= nil then
        for k, v in pairs(entry.inventory) do
            if state.inventory[k] ~= nil and type(v.saved) == "table" then
                state.inventory[k].saved = state.inventory[k].saved or {}
                for l, j in pairs(v.saved) do
                    state.inventory[k].saved[l] = j
                end
            end
        end
    end
    state.visited_funs = {}
    state.registeredChoices = {}
    if Global.isMultiBranches then
        Global.loadBranch(entry.branch)
        Global.current_branch[entry.cb]()
    else
        _G[entry.cb]()
    end
end

function M.create(goBackCb, titleLabel, fp)
    Global.setBackBehavior(goBackCb)
    if titleLabel ~= nil then
        title = titleLabel
    end
    if fp ~= nil then
        forcePlay = fp
    end
    local loaded = progression.load("chaps") or {}
    if #loaded ~= 0 and loaded[1].order ~= nil then
        table.sort(loaded, function(a, b)
            return (a.order or 0) < (b.order or 0)
        end)
    end
    for _, entry in ipairs(loaded) do
        entries[#entries + 1] = entry
    end
    setFocus(1)
    RT.invalidate()
end

function M.key(key)
    if key == "left" then
        setFocus(focus - 1)
    elseif key == "right" then
        setFocus(focus + 1)
    elseif key == "ok" then
        local entry = entries[focus]
        if entry ~= nil and entry.cb ~= nil then
            Global.setBackBehavior(Global.progression.displayChapters)
            Global.load_module("dialog", "1_0_0").create({
                img = entry.img,
                title = entry.label,
                message = "Reprendre l'histoire à partir de ce chapitre ?",
                primary_button_text = "Valider",
                primary_button_cb = function()
                    resume(entry)
                end,
                secondary_button_text = "Annuler",
                secondary_button_cb = Global.progression.displayChapters
            })
        end
    else
        return false
    end
    return true
end

function M.render()
    ui.text(title, 16, 12, 288, 14, true, ui.colors.grey)
    if #entries == 0 then
        ui.text("Aucun chapitre écouté pour le moment.", 16, 80, 288, 16, false, ui.colors.text, 1)
        return
    end
    ui.clip(0, LIST_TOP, ui.W, ui.H - LIST_TOP)
    for i, entry in ipairs(entries) do
        local y = LIST_TOP + (i - 1) * ROW_H - scroll
        if y + ROW_H >= LIST_TOP and y <= ui.H then
            local focused = i == focus
            -- timeline
            ui.rect(20, y + (i == 1 and 34 or 0), 4, (i == 1 or i == #entries) and ROW_H / 2 or ROW_H, ui.colors.grey)
            ui.rect(16, y + 28, 12, 12, focused and ui.colors.accent or ui.colors.grey)
            ui.text(entry.label, 36, y + 10, 196, 16, true, focused and ui.colors.white or ui.colors.dim, 0, 3)
            if entry.img ~= nil then
                local w, h = ui.imageSize(entry.img)
                if w ~= nil then
                    local zoom = math.min(1, 64 / h, 80 / w)
                    ui.image(entry.img, ui.W - 8 - w * zoom, y + (ROW_H - h * zoom) / 2, w * zoom, h * zoom,
                            focused and 255 or 140)
                end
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
