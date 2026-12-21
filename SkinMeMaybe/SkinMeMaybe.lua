-- Skin Me Maybe for WoW Forever
-- No targeting, input simulation, CVars, or changes to the normal tooltip.
local addonName = ...
local events = CreateFrame("Frame")
local db, active, fighting
local spells = { [8613]=true, [8617]=true, [8618]=true, [10768]=true }
local pending, ignored = {}, {}
local tokens = { "mouseover", "softinteract", "target" }
local casting, lootUntil, quietUntil, scanAfter = nil, 0, 0, 0
local nextAlert, elapsed = 0, 0

-- Some unit data is unavailable in combat. Never use secret values as keys.
local function visible(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

local function read(fn, ...)
    if not fn then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return visible(a), visible(b), visible(c), visible(d) end
end

local function inCombat()
    return fighting or InCombatLockdown() or UnitAffectingCombat("player")
end

local function hasSkinning()
    for id in pairs(spells) do
        if read(C_SpellBook and C_SpellBook.IsSpellKnown, id)
            or read(IsPlayerSpell, id) or read(IsSpellKnown, id) then
            return true
        end
    end
    return false
end

local function message(text)
    print("|cffffa4ccSkin Me Maybe|r  " .. text)
end

-- Only the Ignore button catches clicks. The rest of the banner is transparent to input.
local banner = CreateFrame("Frame", nil, UIParent)
banner:SetSize(356, 66)
banner:SetPoint("CENTER", UIParent, "CENTER", 0, 155)
banner:SetFrameStrata("HIGH")
banner:EnableMouse(false)
banner:Hide()
local function rect(x, y, w, h, ...)
    local t = banner:CreateTexture(nil, "BACKGROUND")
    t:SetPoint("TOPLEFT", x, y)
    t:SetSize(w, h)
    t:SetColorTexture(...)
end
rect(0, 0, 356, 66, 0.065, 0.037, 0.070, 0.91)
rect(0, 0, 3, 66, 1, 0.54, 0.70, 1)
rect(13, -11, 44, 44, 0.90, 0.68, 0.38, 1)
local icon = banner:CreateTexture(nil, "ARTWORK")
icon:SetPoint("TOPLEFT", 14, -12)
icon:SetSize(42, 42)
icon:SetTexture("Interface\\Icons\\INV_Misc_Pelt_Wolf_01")
icon:SetTexCoord(.07, .93, .07, .93)
local function label(font, y, r, g, b)
    local f = banner:CreateFontString(nil, "OVERLAY", font)
    f:SetPoint("LEFT", banner, "LEFT", 70, y)
    f:SetWidth(204)
    f:SetJustifyH("LEFT")
    f:SetWordWrap(false)
    f:SetTextColor(r, g, b)
    return f
end
local heading = label("GameFontNormalLarge", 10, 1, .83, .46)
local detail = label("GameFontHighlight", -11, 1, .91, .94)

-- A small visible control with a few extra pixels of padding for quick clicks.
local ignore = CreateFrame("Button", nil, banner)
ignore:SetSize(60, 24)
ignore:SetPoint("RIGHT", banner, "RIGHT", -12, 0)
ignore:SetHitRectInsets(-6, -6, -6, -6)
ignore:EnableMouse(true)
ignore:RegisterForClicks("LeftButtonDown")
local border = ignore:CreateTexture(nil, "BACKGROUND")
border:SetAllPoints(ignore)
border:SetColorTexture(1, .54, .70, .85)
local fill = ignore:CreateTexture(nil, "BORDER")
fill:SetPoint("TOPLEFT", 1, -1)
fill:SetPoint("BOTTOMRIGHT", -1, 1)
fill:SetColorTexture(.28, .10, .19, 1)
local hover = ignore:CreateTexture(nil, "HIGHLIGHT")
hover:SetAllPoints(ignore)
hover:SetColorTexture(1, .56, .74, .22)
local caption = ignore:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
caption:SetPoint("CENTER")
caption:SetText("Ignore")
ignore:SetScript("OnClick", function()
    -- The displayed corpses were already retired by finish() when shown.
    -- Leave any other corpses waiting for their own reminder alone.
    banner:Hide()
end)

local hideAt = 0
banner:SetScript("OnUpdate", function(self)
    local remaining = hideAt - GetTime()
    if remaining <= 0 or inCombat() then self:Hide()
    else self:SetAlpha(math.min(1, remaining * 2)) end
end)

local function show(text, preview)
    if inCombat() then return false end
    banner:SetFrameStrata(preview and "TOOLTIP" or "HIGH")
    heading:SetText("Skin Me Maybe?")
    detail:SetText(text)
    hideAt = GetTime() + 5
    banner:SetAlpha(1)
    banner:Show()
    if db.sound then PlaySound((SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081, "SFX") end
    return true
end

local function reset()
    pending, ignored = {}, {}
    casting, lootUntil, quietUntil, nextAlert, scanAfter = nil, 0, 0, 0, 0
    banner:Hide()
end

local syncPanel, openPanel
local function refresh()
    if not db then return end
    active = db.mode == "on" or (db.mode ~= "off" and hasSkinning())
    if not active then reset() end
    if syncPanel then syncPanel() end
end

local function idOf(unit)
    local id = read(UnitGUID, unit)
    if type(id) == "string" and id:match("^Creature%-") then return id end
end

local function position()
    local x, y, _, map = read(UnitPosition, "player")
    if type(x) == "number" and type(y) == "number" and map and (x ~= 0 or y ~= 0) then
        return x, y, map
    end
end

-- Each loot source gets a separate watch. No reminder until the client's
-- own leather line has actually been seen on this individual corpse.
local function watch(id, now)
    if ignored[id] then return end
    if not pending[id] then
        local x, y, map = position()
        pending[id] = { x=x, y=y, map=map, path=0, expires=now+12, seen=now }
    end
    return pending[id]
end

local function finish(id, now)
    if not id then return end
    pending[id] = nil
    ignored[id] = now + 180
end

local function inspect(unit, id, now)
    if ignored[id] or not read(UnitIsDead, unit) then return end
    local record = pending[id]
    if not record then
        -- Empty corpses and group loot may not yield an item source.
        -- Do not start a watch on a distant target or mouseover.
        if inCombat() or not read(CheckInteractDistance, unit, 3) then return end
    elseif record.checkAt and record.checkAt > now then
        return
    end
    if record then record.checkAt = now + (record.ready and .45 or .09) end
    local tip = read(C_TooltipInfo.GetUnit, unit)
    if not tip or not visible(tip.lines) or (visible(tip.guid) and tip.guid ~= id) then return end
    local readable = false
    for _, line in ipairs(tip.lines) do
        local text = visible(line.leftText)
        if type(text) == "string" then
            readable = true
            text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            if text == (UNIT_SKINNABLE_LEATHER or "Skinnable") then
                local c = visible(line.leftColor)
                if c and visible(c.r) and visible(c.g) and visible(c.b)
                    and c.r > .8 and c.g < .32 and c.b < .32 then
                    pending[id] = nil
                    return
                end
                record = record or watch(id, now)
                if not record.ready then
                    record.ready, record.expires = true, now + 120
                    record.name = read(UnitName, unit) or "Skinnable corpse"
                end
                record.missing = nil
                return
            end
        end
    end
    -- Allow for a brief tooltip refresh. A lost unit token by itself is
    -- normal when walking away and is never taken to mean "skinned".
    if record and record.ready and readable and not inCombat() then
        record.missing = record.missing or now
        if now - record.missing > .35 then pending[id] = nil end
    end
end

local function collectLoot(now)
    lootUntil = now + 60
    for slot = 1, GetNumLootItems() do
        local sources = { pcall(GetLootSourceInfo, slot) }
        if sources[1] then
            for i = 2, #sources, 2 do
                local id = visible(sources[i])
                if type(id) == "string" and id:match("^Creature%-") then
                    local record = watch(id, now)
                    if record then
                        record.seen = now
                        -- Combat can temporarily hide both the token and tooltip.
                        record.expires = math.max(record.expires, now + (inCombat() and 120 or 12))
                    end
                end
            end
        end
    end
end

-- Read the interaction target at cast start. The mouse can move to another
-- corpse while the cast bar is still running.
local function skinTarget(name)
    for _, unit in ipairs(tokens) do
        local id = idOf(unit)
        if id and read(UnitIsDead, unit) and (not name or name == "" or read(UnitName,unit) == name) then
            return id
        end
    end
    local only
    for id, record in pairs(pending) do
        if record.ready and (not name or name == "" or record.name == name) then
            if only then return nil end
            only = id
        end
    end
    return only
end

local function isSkin(id)
    if not id then return false end
    if spells[id] then return true end
    local fn = C_Spell and C_Spell.GetSpellName
    local name = read(fn, id)
    return name and name == read(fn, 8613)
end

local function scan(now)
    for _, unit in ipairs(tokens) do
        local id = idOf(unit)
        if id then inspect(unit, id, now) end
    end
    for id, r in pairs(pending) do
        if not r.checkAt or r.checkAt <= now then
            local unit = read(UnitTokenFromGUID, id)
            if unit and idOf(unit) == id then inspect(unit, id, now) end
        end
    end
end

local function stillClose(id)
    if inCombat() then return false end
    local token = read(UnitTokenFromGUID, id)
    return token and idOf(token) == id and read(CheckInteractDistance, token, 3)
end

local function tick(_, dt)
    if not active then return end
    elapsed = elapsed + dt
    if elapsed < .10 then return end
    dt, elapsed = math.min(.4, elapsed), 0
    local now = GetTime()
    if casting and now > casting.untilTime then casting = nil end
    if now >= scanAfter then
        scan(now)
        scanAfter = now + (next(pending) and .10 or .30)
    end
    for id, expiry in pairs(ignored) do
        if now >= expiry then ignored[id] = nil end
    end
    if not next(pending) then return end
    local blocked = inCombat() or casting or now < lootUntil or now < quietUntil
        or now < nextAlert or UnitIsDeadOrGhost("player")
    local x, y, map = position()
    local step = (read(GetUnitSpeed,"player") or 0) * dt
    local due, example = {}, nil
    for id, r in pairs(pending) do
        if now > r.expires or (map and r.map and r.map ~= map) then
            pending[id] = nil
        else
            local d2
            if x and r.x then
                d2 = (x - r.x)^2 + (y - r.y)^2
            elseif not r.x then
                -- UnitPosition is unavailable in many instances. Path length
                -- is only an estimate and cannot account for doubling back.
                r.path = r.path + step
                d2 = r.path^2
            end
            if not blocked and r.ready and not r.missing and d2 and d2 >= db.yards^2
                and now - r.seen >= .5 and not read(CanLootUnit, id) then
                if not r.x and stillClose(id) then
                    r.path = 0
                else
                    due[#due+1] = id
                    example = r.name
                end
            end
        end
    end
    if #due == 0 then return end
    if #due > 1 then example = #due .. " skinnable corpses" end
    if show(example) then
        nextAlert = now + 2.5
        for _, id in ipairs(due) do finish(id, now) end
    end
end

local function preview()
    if not show("Young Wolf  (test)", true) then message("Test paused during combat.") end
end

local function clearReminders()
    for id in pairs(pending) do finish(id, GetTime()) end
    banner:Hide()
    message("Current reminders cleared.")
end

local function distance(value)
    return math.max(5, math.min(40, math.floor((tonumber(value) or 10) + .5)))
end

-- One set of controls for the native AddOns page and the standalone fallback.
local function registerSettings()
    if openPanel then return end
    local panel = CreateFrame("Frame", "SkinMeMaybeOptions", UIParent)
    panel:Hide()
    panel.name = "Skin Me Maybe"
    local function text(font, x, y, value)
        local t = panel:CreateFontString(nil, "OVERLAY", font)
        t:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -y)
        t:SetText(value)
        return t
    end
    local function button(name, title, x, y, w, click)
        local b = CreateFrame("Button", "SkinMeMaybe"..name, panel, "UIPanelButtonTemplate")
        b:SetSize(w, 26)
        b:SetPoint("TOPLEFT", x, -y)
        b:SetText(title)
        b:SetScript("OnClick", click)
        return b
    end
    text("GameFontNormalLarge", 22, 22, panel.name)
    text("GameFontHighlightSmall", 22, 49, "Changes apply immediately to this character.")
    text("GameFontNormal", 22, 85, "Reminders")
    local status = text("GameFontHighlight", 264, 85, "")
    local modes = {}
    for i, title in ipairs({"Auto", "On", "Off"}) do
        local mode = title:lower()
        modes[mode] = button(title, title, 22 + (i-1)*110, 108, 104, function()
            db.mode = mode
            refresh()
        end)
    end
    local help = text("GameFontHighlightSmall", 22, 143, "")
    local hints = {
        auto = "Only track corpses when you know Skinning.",
        on = "Track even if WoW cannot detect your profession.",
        off = "Tracking is off. Pending reminders have been cleared.",
    }

    text("GameFontNormal", 22, 184, "Reminder distance")
    local yards = text("GameFontHighlight", 264, 184, "")
    local slider = CreateFrame("Slider", "SkinMeMaybeDistance", panel, "OptionsSliderTemplate")
    slider:SetSize(244, 18)
    slider:SetPoint("TOPLEFT", 62, -216)
    slider:SetMinMaxValues(5, 40)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    for _, suffix in ipairs({"Low", "High", "Text"}) do
        local label = slider[suffix] or _G["SkinMeMaybeDistance"..suffix]
        if label then label:SetText("") end
    end
    local function setDistance(value)
        db.yards = distance(value)
        syncPanel()
    end
    local minus = button("Minus", "-", 22, 212, 30, function() setDistance(db.yards-1) end)
    local plus = button("Plus", "+", 316, 212, 30, function() setDistance(db.yards+1) end)
    text("GameFontHighlightSmall", 22, 248, "Walk 5 to 40 yards away. Alerts wait until combat ends.")
    local sound = CreateFrame("CheckButton", "SkinMeMaybeSound", panel, "UICheckButtonTemplate")
    sound:SetSize(28, 28)
    sound:SetPoint("TOPLEFT", 18, -279)
    sound:SetHitRectInsets(0, -180, 0, 0)
    text("GameFontHighlight", 49, 286, "Play a reminder chime")
    sound:SetScript("OnClick", function(self) db.sound = not not self:GetChecked() end)
    button("Preview", "Preview", 22, 334, 99, preview)
    button("Clear", "Clear reminders", 126, 334, 128, clearReminders)
    button("Defaults", "Defaults", 259, 334, 87, function()
        db.mode, db.yards, db.sound = "auto", 10, true
        refresh()
    end)
    text("GameFontHighlightSmall", 22, 374, "Use /mskin help for chat commands.")
    local syncing = false
    syncPanel = function()
        if not db or not panel:IsVisible() then return end
        syncing = true
        for mode, b in pairs(modes) do
            local title = mode:sub(1,1):upper()..mode:sub(2)
            b:SetText(mode == db.mode and ("|cffffa4cc[ "..title.." ]|r") or title)
            b:SetEnabled(mode ~= db.mode)
        end
        status:SetText(active and "|cff80eb9dActive|r" or "|cffffaf93Inactive|r")
        help:SetText(hints[db.mode])
        yards:SetText(db.yards.." yards")
        slider:SetValue(db.yards)
        minus:SetEnabled(db.yards > 5)
        plus:SetEnabled(db.yards < 40)
        sound:SetChecked(db.sound)
        syncing = false
    end
    slider:SetScript("OnValueChanged", function(_, value)
        if not syncing then setDistance(value) end
    end)
    panel:SetScript("OnShow", syncPanel)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory and Settings.OpenToCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        openPanel = function() Settings.OpenToCategory(category:GetID()) end
    else
        panel:SetSize(390, 416)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel:EnableMouse(true)
        local bg = panel:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(panel)
        bg:SetColorTexture(.065, .037, .07, .97)
        local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        close:SetScript("OnClick", function() panel:Hide() end)
        if UISpecialFrames then table.insert(UISpecialFrames, "SkinMeMaybeOptions") end
        openPanel = function() panel:Show() end
    end
end

local function handle(_, event, ...)
    local now = GetTime()
    if event == "ADDON_LOADED" then
        if (...) ~= addonName then return end
        db = type(SkinMeMaybeDB) == "table" and SkinMeMaybeDB or {}
        SkinMeMaybeDB = db
        db.yards = distance(db.yards)
        if db.mode ~= "on" and db.mode ~= "off" then db.mode = "auto" end
        if type(db.sound) ~= "boolean" then db.sound = true end
        refresh()
        registerSettings()
    elseif event == "PLAYER_ENTERING_WORLD" then
        reset()
        fighting = UnitAffectingCombat("player")
        refresh()
    elseif event == "PLAYER_DEAD" or event == "PLAYER_LEAVING_WORLD" then
        reset()
    elseif event == "SPELLS_CHANGED" or event == "SKILL_LINES_CHANGED" then
        refresh()
    elseif event == "PLAYER_REGEN_DISABLED" then
        fighting = true
        banner:Hide()
    elseif event == "PLAYER_REGEN_ENABLED" then
        fighting = false
        quietUntil, scanAfter = now + .65, 0
        for _, r in pairs(pending) do r.checkAt = nil end
    elseif not active then
        return
    elseif event == "LOOT_READY" or event == "LOOT_OPENED" then
        collectLoot(now)
        scanAfter = 0
    elseif event == "LOOT_CLOSED" then
        lootUntil, quietUntil, scanAfter = 0, now + .45, 0
        scan(now)
    elseif event == "UPDATE_MOUSEOVER_UNIT" or event == "PLAYER_TARGET_CHANGED" then
        scanAfter = 0
        local unit = event == "UPDATE_MOUSEOVER_UNIT" and "mouseover" or "target"
        local id = idOf(unit)
        if id then inspect(unit, id, now) end
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        local unit = visible(...)
        local id = unit and idOf(unit)
        if id and pending[id] then inspect(unit, id, now) end
    else
        local unit, a, b, c = ...
        if visible(unit) ~= "player" then return end
        local sent = event == "UNIT_SPELLCAST_SENT"
        local spell = visible(b)
        if sent then spell = visible(c) end
        if not isSkin(spell) then return end
        if sent or event == "UNIT_SPELLCAST_START" then
            local name = sent and visible(a) or nil
            local id = (not sent and casting and casting.id) or skinTarget(name)
            casting = { id=id, untilTime=now+8 }
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            finish((casting and casting.id) or skinTarget(), now)
            casting, quietUntil = nil, now + .5
        else
            -- Failed or interrupted skins should still produce reminders.
            casting = nil
        end
    end
end

events:SetScript("OnEvent", handle)
events:SetScript("OnUpdate", tick)
for _, event in ipairs({
    "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "PLAYER_DEAD",
    "SPELLS_CHANGED", "SKILL_LINES_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "UPDATE_MOUSEOVER_UNIT",
    "PLAYER_TARGET_CHANGED", "NAME_PLATE_UNIT_ADDED",
}) do events:RegisterEvent(event) end
for _, suffix in ipairs({ "SENT", "START", "SUCCEEDED", "FAILED", "INTERRUPTED" }) do
    events:RegisterUnitEvent("UNIT_SPELLCAST_" .. suffix, "player")
end

SLASH_SKINMEMAYBE1 = "/mskin"
SLASH_SKINMEMAYBE2 = "/skinmemaybe"
SlashCmdList.SKINMEMAYBE = function(input)
    local command = input:lower():match("^%s*(.-)%s*$")
    if command == "" or command == "settings" or command == "options" then
        if inCombat() then message("Open settings after combat.") else openPanel() end
        return
    elseif command == "test" then
        preview()
        return
    elseif command == "on" or command == "off" or command == "auto" then
        db.mode = command
        refresh()
    elseif command == "sound" then
        db.sound = not db.sound
    elseif command == "clear" then
        clearReminders()
        return
    elseif command:match("^%d+$") and tonumber(command) >= 5 and tonumber(command) <= 40 then
        db.yards = tonumber(command)
    elseif command ~= "status" then
        message("/mskin opens settings. Commands: status, test, sound, 5-40 (yards), auto, on, off, clear")
    end
    syncPanel()
    message((active and "Active" or "Inactive") .. " (" .. db.mode .. ")  |  " ..
        db.yards .. " yards  |  Sound " .. (db.sound and "on" or "off"))
end
