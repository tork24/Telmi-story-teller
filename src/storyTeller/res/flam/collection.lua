-- Flam "collection": inventory grid (2 columns). OK opens the item detail.

local RT = FLAM
local ui = require("telmi-ui")

local collection = {}
collection.args = nil
collection.items = {}

local focus = nil
local scroll = 0
local hideUse = true

local CELL_W = 148
local GRID_X = 12
local GRID_TOP = 36
local ROW_GAP = 12

local function isLocked(itemData)
    return itemData.saved ~= nil and itemData.saved.locked == true
end

local function itemImage(item, focused)
    local d = item.data
    if isLocked(d) then
        if focused and d.img_locked_hovered ~= nil then
            return d.img_locked_hovered
        end
        return d.img_locked or d.img
    end
    if focused and d.img_hovered ~= nil then
        return d.img_hovered
    end
    return d.img
end

local function layout()
    local y = 0
    local rowH = 0
    for i, item in ipairs(collection.items) do
        local col = (i - 1) % 2
        if col == 0 and i > 1 then
            y = y + rowH + ROW_GAP
            rowH = 0
        end
        local _, imgH = ui.imageSize(itemImage(item, false))
        imgH = imgH or 60
        item.x = GRID_X + col * CELL_W
        item.y = y
        item.imgH = imgH
        item.h = imgH + 4 + ui.textHeight(item.data.title, 122, 12, true)
        rowH = math.max(rowH, item.h)
    end
    return y + rowH
end

local function setFocus(index)
    local item = collection.items[index]
    if item == nil then
        return
    end
    focus = index
    layout()
    scroll = ui.scrollTo(scroll, item.y, item.y + item.h, ui.H - GRID_TOP)
    local audioPath = item.data.audio
    if isLocked(item.data) and item.data.audio_locked ~= nil then
        audioPath = item.data.audio_locked
    end
    if audioPath ~= nil then
        Global.requestAudioPlay({ path = audioPath, priority = true })
    end
    RT.invalidate()
end

function collection.showDetail(args)
    Global.load_module("detail", "").create(args)
end

local function click(item)
    local itemData = item.data
    local args = collection.args
    if isLocked(itemData) then
        return
    end
    if itemData.noDetail ~= nil and args.override == nil then
        return
    end
    local cbArgs = { name = "collection", version = "", args = args }
    if args.override ~= nil then
        for _, o in pairs(args.override) do
            if o.item ~= nil and o.item == itemData then
                if o.overrideClick ~= nil then
                    Global.setBackModule(cbArgs)
                    return o.overrideClick(o.item)
                elseif o.overrideAudio ~= nil or o.overrideCallback ~= nil then
                    return collection.showDetail({
                        item = itemData,
                        backModule = cbArgs,
                        hideUse = hideUse,
                        overrideAudio = o.overrideAudio,
                        overrideCallback = o.overrideCallback
                    })
                end
            end
        end
    end
    collection.showDetail({ item = itemData, backModule = cbArgs, hideUse = hideUse })
end

function collection.create(args)
    collection.items = {}
    collection.args = args
    hideUse = true
    if args.hideUse ~= nil then
        hideUse = args.hideUse
    end
    if args.items ~= nil then
        for _, v in ipairs(args.items) do
            local saved = v.saved or {}
            if saved.hidden ~= true and (args.group == nil or (v.group ~= nil and args.group == v.group)) then
                collection.items[#collection.items + 1] = { data = v }
            end
        end
    end
    if args.audio ~= nil then
        Global.requestAudioPlay({ path = args.audio })
    else
        setFocus(1)
    end
    if args.back_cb ~= nil then
        Global.setBackBehavior(args.back_cb)
    end
    RT.invalidate()
end

function collection.recreate(args)
    Global.load_module("collection", "").create(args)
end

function collection.key(key)
    if #collection.items == 0 then
        return false
    end
    if key == "left" then
        if focus == nil then
            setFocus(1)
        elseif focus > 1 then
            setFocus(focus - 1)
        end
    elseif key == "right" then
        if focus == nil then
            setFocus(1)
        elseif focus < #collection.items then
            setFocus(focus + 1)
        end
    elseif key == "ok" then
        if focus == nil then
            setFocus(1)
        else
            click(collection.items[focus])
        end
    else
        return false
    end
    return true
end

function collection.render()
    ui.text(collection.args.title, GRID_X, 10, 296, 16, true, ui.colors.white, 0, 1)
    if #collection.items == 0 then
        ui.text(collection.args.empty_text or "Vide", GRID_X, 80, 296, 14, true, ui.colors.grey, 1)
        return
    end
    layout()
    ui.clip(0, GRID_TOP - 4, ui.W, ui.H - GRID_TOP + 4)
    for i, item in ipairs(collection.items) do
        local y = GRID_TOP + item.y - scroll
        if y + item.h >= GRID_TOP - 4 and y <= ui.H then
            local focused = i == focus
            local img = itemImage(item, focused)
            local w = ui.imageSize(img)
            if w ~= nil then
                ui.image(img, item.x + (CELL_W - w) / 2, y)
            end
            local titleY = y + item.imgH + 4
            if focused then
                ui.rect(item.x + 10, titleY - 2, CELL_W - 20, item.h - item.imgH - 2, ui.colors.accent)
            end
            ui.text(item.data.title, item.x + (CELL_W - 122) / 2, titleY, 122, 12, true,
                    focused and ui.colors.accentText or ui.colors.text, 1)
        end
    end
    ui.clip()
end

function collection.clean()
    Global.requestAudioStop()
    collection.items = {}
    collection.args = nil
end

return collection
