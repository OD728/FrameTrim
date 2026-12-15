-- Frame Trim: hides your name and level (with the round badge behind the
-- level) on the player frame, and your pet's name. Optionally shows the
-- target's threat as a small colored bar with the % below the target frame
-- and hides the default threat box. Nothing else is changed.

local _, QF = ...
local DEFAULTS = { threatBar = true, locked = true, width = 110, height = 12, border = 1,
    shadow = true, hideName = true, hideLevel = true, hidePet = true, hideTName = false, hideTLevel = false, color = "catppuccin", bright = 1 }
local function opt(k)
    local db = FrameTrimDB
    if db == nil or db[k] == nil then return DEFAULTS[k] end
    return db[k]
end

-- Keeps a region invisible while its option is on, whatever shows it again
-- (Blizzard on level-up or zoning, a UI theme recoloring it, ...). Turning the
-- option off brings the region back.
local hiders = {}
local function keepHidden(region, key, alsoHide)
    if not region then return end
    local busy
    local function apply()
        if busy then return end
        busy = true
        if opt(key) then
            region:SetAlpha(0)
            if alsoHide then region:Hide() end
        else
            region:SetAlpha(1)
            if alsoHide and region.Show then region:Show() end
        end
        busy = false
    end
    hooksecurefunc(region, "SetAlpha", apply)
    hooksecurefunc(region, "Show", apply)
    if region.SetShown then hooksecurefunc(region, "SetShown", apply) end
    hiders[#hiders + 1] = apply
    apply()
end
local function applyHides() for _, f in ipairs(hiders) do f() end end

-- Threat % box -----------------------------------------------------------------
local function findIn(root, matcher)
    local seen = {}
    local function walk(obj, depth)
        if type(obj) ~= "table" or seen[obj] or depth > 4 then return end
        seen[obj] = true
        for k, v in pairs(obj) do
            if type(k) == "string" and type(v) == "table" and v.GetObjectType then
                if matcher(k:lower()) then return v end
                local r = walk(v, depth + 1)
                if r then return r end
            end
        end
    end
    return walk(root, 0)
end

local numBox
local function findNumBox()
    if TargetFrameNumericalThreat then return TargetFrameNumericalThreat end
    if TargetFrame and TargetFrame.threatNumericIndicator then return TargetFrame.threatNumericIndicator end
    return TargetFrame and findIn(TargetFrame, function(k)
        return k:find("numericalthreat", 1, true) or k:find("threatnumeric", 1, true)
    end)
end

local bar
local PREVIEW = 65

local function classColor()
    local _, class = UnitClass("player")
    local c = class and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 1, 0.82, 0
end

-- Fill color: the threat status color, or a gradient from the color presets.
local previewName
local function paintFill(status)
    local tex = bar:GetStatusBarTexture()
    local key = opt("color")
    local set = QF.MIXES[key]
    if set then
        -- "Each target": every mob gets its own pair from the set.
        local name, h = previewName or UnitName("target") or "", 0
        for i = 1, #name do h = (h * 31 + name:byte(i)) % 100003 end
        key = set[h % #set + 1]
    end
    local pal = QF.PALETTES[key]
    if key == "class" then
        local r, g, b = classColor()
        pal = { { r * 0.55, g * 0.55, b * 0.55 }, { math.min(1, r * 1.15), math.min(1, g * 1.15), math.min(1, b * 1.15) } }
    end
    if not pal then
        local r, g, b = 0.7, 0.7, 0.7
        if GetThreatStatusColor then r, g, b = GetThreatStatusColor(status or 0) end
        bar:SetStatusBarColor(r, g, b)
        return
    end
    local k = opt("bright")
    local a, c = pal[1], pal[2]
    bar:SetStatusBarColor(1, 1, 1)
    local ok = CreateColor and tex.SetGradient and pcall(tex.SetGradient, tex, "HORIZONTAL",
        CreateColor(a[1] * k, a[2] * k, a[3] * k, 1), CreateColor(c[1] * k, c[2] * k, c[3] * k, 1))
    if not ok then
        bar:SetStatusBarColor((a[1] + c[1]) / 2 * k, (a[2] + c[2]) / 2 * k, (a[3] + c[3]) / 2 * k)
    end
end

local function placeBar()
    if not bar then return end
    bar:ClearAllPoints()
    local p = FrameTrimDB and FrameTrimDB.pos
    if p then
        bar:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        bar:SetPoint("TOP", TargetFrame, "BOTTOM", 0, 4)
    end
end

-- Size, border and shadow.
local function styleBar()
    if not bar then return end
    local w, h, bd = opt("width"), opt("height"), opt("border")
    bar:SetSize(w, h)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar.edge:ClearAllPoints()
    bar.edge:SetPoint("TOPLEFT", -bd, bd)
    bar.edge:SetPoint("BOTTOMRIGHT", bd, -bd)
    bar.edge:SetShown(bd > 0)
    local sh = opt("shadow")
    bar.shadow1:SetShown(sh)
    bar.shadow2:SetShown(sh)
    bar.shadow1:ClearAllPoints()
    bar.shadow1:SetPoint("TOPLEFT", -bd - 2, bd + 2)
    bar.shadow1:SetPoint("BOTTOMRIGHT", bd + 2, -bd - 4)
    bar.shadow2:ClearAllPoints()
    bar.shadow2:SetPoint("TOPLEFT", -bd - 4, bd + 4)
    bar.shadow2:SetPoint("BOTTOMRIGHT", bd + 4, -bd - 7)
    bar.text:SetFont(STANDARD_TEXT_FONT, math.max(8, math.min(14, h - 2)), "OUTLINE")
end

local function buildBar()
    if bar or not TargetFrame then return end
    bar = CreateFrame("StatusBar", "FrameTrimThreatBar", UIParent)
    bar:SetFrameStrata("MEDIUM")
    bar:SetMinMaxValues(0, 100)
    bar:SetMovable(true)
    bar:SetClampedToScreen(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function(self) if not opt("locked") then self:StartMoving() end end)
    bar:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        FrameTrimDB.pos = { p, rp, x, y }
    end)
    bar.shadow2 = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
    bar.shadow2:SetColorTexture(0, 0, 0, 0.18)
    bar.shadow1 = bar:CreateTexture(nil, "BACKGROUND", nil, -7)
    bar.shadow1:SetColorTexture(0, 0, 0, 0.3)
    bar.edge = bar:CreateTexture(nil, "BACKGROUND", nil, -6)
    bar.edge:SetColorTexture(0, 0, 0, 1)
    bar.bg = bar:CreateTexture(nil, "BACKGROUND", nil, -5)
    bar.bg:SetAllPoints()
    bar.bg:SetColorTexture(0.08, 0.08, 0.08, 0.85)
    bar.text = bar:CreateFontString(nil, "OVERLAY")
    bar.text:SetPoint("CENTER", 0, 0)
    bar.text:SetShadowOffset(1, -1)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    styleBar()
    placeBar()
    bar:Hide()
end

local function updateBar()
    if not bar then return end
    if not opt("threatBar") then
        bar:Hide() bar:EnableMouse(false)
        if bar.demo then bar.demo = nil bar:SetScript("OnUpdate", nil) previewName = nil end
        return
    end
    bar:EnableMouse(not opt("locked"))
    local win = FrameTrim_Window
    if not opt("locked") or (win and win:IsShown()) then
        -- Settings open or bar unlocked: a sample bar that sweeps up and down
        -- so every color setting can be seen at work.
        if not bar.demo then
            bar.demo = true
            bar.t, bar.cycle = 0, 0
            bar:SetScript("OnUpdate", function(self, dt)
                self.t = self.t + dt
                local ph = (self.t % 6) / 6
                local pct = ph < 0.5 and ph * 2 * 100 or (1 - ph) * 2 * 100
                local cycle = math.floor(self.t / 6)
                if cycle ~= self.cycle then self.cycle = cycle end
                previewName = "demo" .. cycle
                local status = pct < 40 and 0 or pct < 70 and 1 or pct < 98 and 2 or 3
                self:SetValue(pct)
                paintFill(status)
                self.text:SetText(format("%d%%", pct))
            end)
        end
        bar:Show()
        return
    end
    if bar.demo then
        bar.demo = nil
        bar:SetScript("OnUpdate", nil)
        previewName = nil
    end
    if UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target") then
        local isTanking, status, pct = UnitDetailedThreatSituation("player", "target")
        status = status or UnitThreatSituation("player", "target")
        if status or pct then
            status = status or 0
            if not pct and isTanking then pct = 100 end
            pct = pct or 0
            bar:SetValue(pct)
            paintFill(status)
            bar.text:SetText(format("%d%%", pct))
            bar:Show()
            return
        end
    end
    bar:Hide()
end

local function refreshBar()
    styleBar()
    placeBar()
    updateBar()
end

local function applyNumBox()
    numBox = numBox or findNumBox()
    if not numBox then return end
    if not numBox.qfHooked then
        numBox.qfHooked = true
        local function hide(self) if opt("threatBar") then self:Hide() end end
        hooksecurefunc(numBox, "Show", hide)
        hooksecurefunc(numBox, "SetShown", function(self, v) if v then hide(self) end end)
    end
    if opt("threatBar") then numBox:Hide() end
end

-- Options -------------------------------------------------------------------
local function setOpt(k, v)
    FrameTrimDB = FrameTrimDB or {}
    FrameTrimDB[k] = v
    applyNumBox()
    applyHides()
    refreshBar()
end

local function buildOptions()
    -- The settings window (/qf): movable, Esc closes it.
    local panel = CreateFrame("Frame", "FrameTrimOptions", UIParent, "BackdropTemplate")
    panel:SetSize(420, 850)
    panel:SetPoint("CENTER", 0, 40)
    panel:SetFrameStrata("DIALOG")
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:SetClampedToScreen(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    panel:SetBackdropColor(0.07, 0.07, 0.09, 0.96)
    panel:SetBackdropBorderColor(0.8, 0.64, 1, 0.8)
    panel:Hide()
    tinsert(UISpecialFrames, "FrameTrimOptions")
    panel:SetScript("OnHide", function() refreshBar() end)
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("|cffcca3ffFrame Trim|r")
    local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    sub:SetPoint("LEFT", title, "RIGHT", 10, 0)
    sub:SetText("Drag to move, Esc to close")
    local x = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    x:SetPoint("TOPRIGHT", 0, 0)
    FrameTrim_Window = panel
    local widgets, y = {}, -48
    local function refresh() for _, w in ipairs(widgets) do w() end end
    panel:SetScript("OnShow", function() refresh() refreshBar() end)

    local function check(label, key)
        local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        cb:SetPoint("TOPLEFT", 16, y)
        y = y - 28
        cb.text = cb.text or cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        cb.text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
        cb.text:SetText(label)
        cb:SetScript("OnClick", function(self) setOpt(key, self:GetChecked() and true or false) end)
        widgets[#widgets + 1] = function() cb:SetChecked(opt(key)) end
    end
    local function stepper(label, key, step, lo, hi, fmt)
        local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        fs:SetPoint("TOPLEFT", 20, y - 4)
        fs:SetText(label)
        local plus = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        plus:SetSize(24, 22) plus:SetText("+") plus:SetPoint("TOPLEFT", 330, y)
        local val = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        val:SetPoint("TOPLEFT", 270, y - 4) val:SetWidth(56) val:SetJustifyH("CENTER")
        local minus = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        minus:SetSize(24, 22) minus:SetText("-") minus:SetPoint("TOPLEFT", 242, y)
        y = y - 28
        local function bump(d)
            local v = math.floor((opt(key) + d) / step + 0.5) * step
            setOpt(key, tonumber(format("%.2f", math.max(lo, math.min(hi, v)))))
            refresh()
        end
        minus:SetScript("OnClick", function() bump(-step) end)
        plus:SetScript("OnClick", function() bump(step) end)
        widgets[#widgets + 1] = function() val:SetText(fmt(opt(key))) end
    end

    local h = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    h:SetPoint("TOPLEFT", 20, y - 2)
    h:SetText("Player frame")
    y = y - 22
    check("Hide my name", "hideName")
    check("Hide my level (and the round badge behind it)", "hideLevel")
    check("Hide my pet's name", "hidePet")
    local ht = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    ht:SetPoint("TOPLEFT", 20, y - 6)
    ht:SetText("Target frame")
    y = y - 28
    check("Hide the target's name", "hideTName")
    check("Hide the target's level", "hideTLevel")
    local h2 = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    h2:SetPoint("TOPLEFT", 20, y - 6)
    h2:SetText("Target threat bar")
    y = y - 28
    check("Show target threat as a bar with % (hides the default threat box)", "threatBar")
    check("Lock the bar (untick to drag it)", "locked")
    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetSize(140, 22) reset:SetText("Reset position") reset:SetPoint("TOPLEFT", 20, y)
    reset:SetScript("OnClick", function() FrameTrimDB.pos = nil placeBar() end)
    y = y - 34
    stepper("Width", "width", 5, 60, 260, function(v) return v end)
    stepper("Height", "height", 1, 6, 30, function(v) return v end)
    stepper("Border", "border", 1, 0, 4, function(v) return v end)
    stepper("Color brightness", "bright", 0.1, 0.3, 1, function(v) return format("%d%%", v * 100) end)
    check("Shadow", "shadow")

    -- Color grid, like Cooldown Skin's: a row per scheme; the first swatch is
    -- "each target" (every mob gets its own pair), then the six pairs.
    local colorTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    colorTitle:SetPoint("TOPLEFT", 20, y - 2)
    y = y - 24
    local swatches = {}
    local function gradient(tex, a, c)
        local ok = CreateColor and tex.SetGradient and pcall(tex.SetGradient, tex, "HORIZONTAL",
            CreateColor(a[1], a[2], a[3], 1), CreateColor(c[1], c[2], c[3], 1))
        if not ok then tex:SetColorTexture((a[1] + c[1]) / 2, (a[2] + c[2]) / 2, (a[3] + c[3]) / 2, 1) end
    end
    local function swatch(x, key, fill)
        local b = CreateFrame("Button", nil, panel)
        b:SetSize(40, 16)
        b:SetPoint("TOPLEFT", x, y)
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetAllPoints()
        t:SetColorTexture(1, 1, 1, 1)
        fill(b, t)
        b.sel = b:CreateTexture(nil, "OVERLAY")
        b.sel:SetPoint("TOPLEFT", -2, 2) b.sel:SetPoint("BOTTOMRIGHT", 2, -2)
        b.sel:SetColorTexture(1, 1, 1, 1)
        b.sel:SetDrawLayer("BACKGROUND", -1)
        b.sel:Hide()
        b:SetScript("OnClick", function() setOpt("color", key) refresh() end)
        b:SetScript("OnEnter", function() colorTitle:SetText("Colors: " .. QF.colorName(key)) end)
        b:SetScript("OnLeave", function() colorTitle:SetText("Colors: " .. QF.colorName(opt("color"))) end)
        swatches[#swatches + 1] = b
        b.key = key
    end
    local function row(label, keyFirst, firstFill, list)
        local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", 20, y - 2)
        fs:SetText(label)
        if keyFirst then swatch(110, keyFirst, firstFill) end
        for i, key in ipairs(list or {}) do
            swatch(110 + 44 * i, key, function(_, t) gradient(t, QF.PALETTES[key][1], QF.PALETTES[key][2]) end)
        end
        y = y - 22
    end
    local function striped(set)
        return function(b)
            local n = #set
            for i, key in ipairs(set) do
                local s = b:CreateTexture(nil, "OVERLAY")
                s:SetSize(40 / n, 16)
                s:SetPoint("LEFT", (i - 1) * 40 / n, 0)
                s:SetColorTexture(1, 1, 1, 1)
                gradient(s, QF.PALETTES[key][1], QF.PALETTES[key][2])
            end
        end
    end
    row("Threat status", "status", function(_, t)
        t:SetColorTexture(1, 0.8, 0.1, 1)
    end)
    row("Class", "class", function(_, t)
        local r, g, c = classColor()
        gradient(t, { r * 0.55, g * 0.55, c * 0.55 }, { math.min(1, r * 1.15), math.min(1, g * 1.15), math.min(1, c * 1.15) })
    end)
    for _, set in ipairs(QF.ORDER) do
        row(QF.FAMILY_NAMES[set], set, striped(QF.MIXES[set]), QF.MIXES[set])
    end
    widgets[#widgets + 1] = function()
        colorTitle:SetText("Colors: " .. QF.colorName(opt("color")))
        for _, b in ipairs(swatches) do b.sel:SetShown(b.key == opt("color")) end
    end

    -- The AddOns list entry: a short page with a button that opens the window.
    local stub = CreateFrame("Frame")
    stub.name = "Frame Trim"
    local st = stub:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    st:SetPoint("TOPLEFT", 16, -16)
    st:SetText("|cffcca3ffFrame Trim|r")
    local open = CreateFrame("Button", nil, stub, "UIPanelButtonTemplate")
    open:SetSize(200, 26) open:SetText("Open settings (/ft)") open:SetPoint("TOPLEFT", 16, -50)
    open:SetScript("OnClick", function()
        if HideUIPanel and SettingsPanel then HideUIPanel(SettingsPanel) end
        panel:Show()
    end)
    if Settings and Settings.RegisterCanvasLayoutCategory then
        local cat = Settings.RegisterCanvasLayoutCategory(stub, stub.name)
        Settings.RegisterAddOnCategory(cat)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(stub)
    end
end

SLASH_FRAMETRIM1 = "/frametrim"
SLASH_FRAMETRIM2 = "/ft"
SLASH_FRAMETRIM3 = "/qf"
SlashCmdList.FRAMETRIM = function()
    local w = FrameTrim_Window
    if w then w:SetShown(not w:IsShown()) end
end

local function setup()
    -- Settings from the old name (Quiet Frame) carry over.
    if not FrameTrimDB then FrameTrimDB = QuietFrameDB or {} end
    keepHidden(PlayerName, "hideName")
    keepHidden(PlayerLevelText, "hideLevel")
    keepHidden(PetName, "hidePet")
    local main = PlayerFrame and PlayerFrame.PlayerFrameContent
        and PlayerFrame.PlayerFrameContent.PlayerFrameContentMain
    keepHidden(main and main.LevelBackgroundCircle, "hideLevel", true)
    -- Target frame: retail-style layout (what mUI uses) or the older globals.
    local tmain = TargetFrame and TargetFrame.TargetFrameContent
        and TargetFrame.TargetFrameContent.TargetFrameContentMain
    keepHidden((tmain and tmain.Name) or TargetFrameTextureFrameName, "hideTName")
    keepHidden((tmain and tmain.LevelText) or TargetFrameTextureFrameLevelText, "hideTLevel")
    buildBar()
    applyNumBox()
    refreshBar()
    buildOptions()
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_TARGET_CHANGED")
f:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE")
f:RegisterEvent("UNIT_THREAT_LIST_UPDATE")
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then setup() else applyNumBox() updateBar() end
end)
