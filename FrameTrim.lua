-- Frame Trim: hides your name and level (with the round badge behind the
-- level) on the player frame, and your pet's name. Optionally shows the
-- target's threat as a small colored bar with the % below the target frame
-- and hides the default threat box. Nothing else is changed.

local _, QF = ...
local DEFAULTS = { threatBar = true, locked = true, width = 110, height = 12, border = 1,
    shadow = true, hideName = true, hideLevel = true, hidePet = true, fadePlayer = false, fadeAlpha = 0.2, fadeTarget = true, fadeHurt = true, tab = "frames", hideTName = false, hideTLevel = false, color = "status", bright = 1 }
local applyFade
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
    applyFade()
    refreshBar()
end

-- Settings window: same look as Cooldown Skin, Warlock Flyout and the other
-- addons (dark panel, lavender accent). /ft, the AddOns page and the minimap
-- addon menu open it.
local UI_FILL = { 0.05, 0.05, 0.06 }
local UI_EDGE = { 0.30, 0.30, 0.33 }
local UI_ACCENT = { 0.80, 0.64, 1.00 }
local UI_W, UI_PAD = 340, 16
local UI_INNER = UI_W - 2 * UI_PAD

local function uiEdges(f, fill, alpha)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(fill[1], fill[2], fill[3], alpha or 1)
    for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
                         { "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true } }) do
        local t = f:CreateTexture(nil, "BORDER")
        t:SetPoint(e[1]); t:SetPoint(e[2])
        if e[3] then t:SetWidth(1) else t:SetHeight(1) end
        t:SetColorTexture(UI_EDGE[1], UI_EDGE[2], UI_EDGE[3], 1)
    end
end

local function uiButton(parent, text, w)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w or UI_INNER, 22)
    uiEdges(b, { 0.12, 0.12, 0.13 })
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(UI_ACCENT[1], UI_ACCENT[2], UI_ACCENT[3], 0.15)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.label:SetPoint("LEFT", 6, 0)
    b.label:SetPoint("RIGHT", -6, 0)
    b.label:SetWordWrap(false)
    b.label:SetText(text)
    return b
end

local function pct(v) return format("%d%%", math.floor(v * 100 + 0.5)) end
local function px(v) return format("%d px", v) end

local function buildPanel()
    local f = CreateFrame("Frame", "FrameTrimOptions", UIParent)
    f:SetSize(UI_W, 400)
    f:SetPoint("CENTER", 0, 60)
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    uiEdges(f, UI_FILL, 0.95)

    local close = CreateFrame("Button", nil, f)
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", -8, -8)
    local x = close:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    x:SetPoint("CENTER")
    x:SetText("\195\151")
    x:SetTextColor(UI_ACCENT[1], UI_ACCENT[2], UI_ACCENT[3])
    close:SetScript("OnEnter", function() x:SetTextColor(1, 1, 1) end)
    close:SetScript("OnLeave", function() x:SetTextColor(UI_ACCENT[1], UI_ACCENT[2], UI_ACCENT[3]) end)
    close:SetScript("OnClick", function() f:Hide() end)

    local logo = f:CreateTexture(nil, "ARTWORK")
    logo:SetSize(32, 32)
    logo:SetPoint("TOPLEFT", UI_PAD, -UI_PAD)
    logo:SetTexture("Interface\\AddOns\\FrameTrim\\Icon")
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -1)
    title:SetText("Frame Trim")
    title:SetTextColor(UI_ACCENT[1], UI_ACCENT[2], UI_ACCENT[3])
    local sub = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    sub:SetText("Changes apply at once. Drag to move, Esc to close.")

    local widgets = {}
    local function refreshWidgets() for _, w in ipairs(widgets) do w() end end

    -- Three tabs keep the window small; each page has its own top-down cursor.
    local TAB_Y, PAGE_Y = -(UI_PAD + 32 + 8), -(UI_PAD + 32 + 8 + 30)
    local pages, tabBtns, heights, cur, y = {}, {}, {}, nil, 0
    local function showPage(name)
        for n, p in pairs(pages) do p:SetShown(n == name) end
        for n, b in pairs(tabBtns) do
            b.label:SetTextColor(n == name and UI_ACCENT[1] or 1, n == name and UI_ACCENT[2] or 1, n == name and UI_ACCENT[3] or 1)
        end
        FrameTrimDB.tab = name
    end
    local function newPage(name, label, xo, w)
        local p = CreateFrame("Frame", nil, cur)
        p:SetPoint("TOPLEFT", 0, PAGE_Y)
        p:SetPoint("BOTTOMRIGHT", 0, 0)
        pages[name] = p
        local b = uiButton(cur, label, w)
        b.label:SetJustifyH("CENTER")
        b:SetPoint("TOPLEFT", UI_PAD + xo, TAB_Y)
        b:SetScript("OnClick", function() showPage(name) end)
        tabBtns[name] = b
        cur, y = p, 0
    end
    local function endPage(name) heights[name] = -y end
    local function head(text)
        y = y - 6
        local fs = cur:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fs:SetPoint("TOPLEFT", UI_PAD, y)
        fs:SetText(text)
        local rule = cur:CreateTexture(nil, "BORDER")
        rule:SetHeight(1)
        rule:SetColorTexture(UI_EDGE[1], UI_EDGE[2], UI_EDGE[3], 0.8)
        rule:SetPoint("LEFT", fs, "RIGHT", 8, 0)
        rule:SetPoint("RIGHT", cur, "RIGHT", -UI_PAD, 0)
        y = y - 22
    end
    local function row()
        local r = CreateFrame("Frame", nil, cur)
        r:SetSize(UI_INNER, 24)
        r:SetPoint("TOPLEFT", UI_PAD, y)
        y = y - 28
        return r
    end
    local function check(text, key)
        local r = row()
        local c = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
        c:SetSize(24, 24)
        c:SetPoint("LEFT", -3, 0)
        local fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs:SetPoint("LEFT", c, "RIGHT", 4, 0)
        fs:SetText(text)
        c:SetScript("OnClick", function(self) setOpt(key, self:GetChecked() and true or false); refreshWidgets() end)
        widgets[#widgets + 1] = function() c:SetChecked(opt(key) and true or false) end
    end
    -- label ......... [-] value [+]
    local function stepper(text, key, step, lo, hi, fmt)
        local r = row()
        local fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs:SetPoint("LEFT")
        fs:SetText(text)
        local plus = uiButton(r, "+", 24)
        plus:SetPoint("RIGHT")
        local value = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        value:SetWidth(52)
        value:SetJustifyH("CENTER")
        value:SetPoint("RIGHT", plus, "LEFT", -4, 0)
        local minus = uiButton(r, "-", 24)
        minus:SetPoint("RIGHT", value, "LEFT", -4, 0)
        plus.label:SetJustifyH("CENTER")
        minus.label:SetJustifyH("CENTER")
        local function bump(d)
            local v = math.floor((opt(key) + d) / step + 0.5) * step
            setOpt(key, tonumber(format("%.2f", math.max(lo, math.min(hi, v)))))
            refreshWidgets()
        end
        minus:SetScript("OnClick", function() bump(-step) end)
        plus:SetScript("OnClick", function() bump(step) end)
        widgets[#widgets + 1] = function() value:SetText(fmt(opt(key))) end
    end

    newPage("frames", "Frames", 0, 100)
    head("Player frame")
    check("Hide my name", "hideName")
    check("Hide my level (and its round badge)", "hideLevel")
    check("Hide my pet's name", "hidePet")

    head("Fade out of combat")
    check("Fade my player frame out when not in combat", "fadePlayer")
    stepper("Faded opacity", "fadeAlpha", 0.05, 0, 0.8, pct)
    check("Keep it visible while I have a target", "fadeTarget")
    check("Keep it visible while health or mana is not full", "fadeHurt")

    head("Target frame")
    check("Hide the target's name", "hideTName")
    check("Hide the target's level", "hideTLevel")

    endPage("frames")

    newPage("bar", "Threat bar", 104, 100)
    head("Threat bar")
    check("Show target threat as a bar with %", "threatBar")
    check("Lock the bar (untick to drag it)", "locked")
    local reset = uiButton(cur, "Reset bar position")
    reset.label:SetJustifyH("CENTER")
    reset:SetPoint("TOPLEFT", UI_PAD, y)
    reset:SetScript("OnClick", function() FrameTrimDB.pos = nil placeBar() end)
    y = y - 28
    stepper("Width", "width", 5, 60, 260, px)
    stepper("Height", "height", 1, 6, 30, px)
    stepper("Border", "border", 1, 0, 4, px)
    check("Shadow", "shadow")

    endPage("bar")

    newPage("colors", "Colors", 208, 100)
    -- Color menu, as in Cooldown Skin: one row per set. The striped swatch gives
    -- a pair of colors per swatch.
    -- Click to pick, hover for the name; the white ring marks the current choice.
    local current = cur:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    current:SetPoint("TOPLEFT", UI_PAD, y - 2)
    y = y - 22
    local SW_W, SW_H, SW_GAP, ROW_H = 30, 14, 4, 19
    local LABEL_W = UI_INNER - 6 * (SW_W + SW_GAP) + SW_GAP
    local SQUARE = "Interface\\Buttons\\WHITE8X8"
    local swatches = {}
    local function gradient(t, a, c)
        local ok = CreateColor and t.SetGradient and pcall(t.SetGradient, t, "HORIZONTAL",
            CreateColor(a[1], a[2], a[3], 1), CreateColor(c[1], c[2], c[3], 1))
        if not ok then t:SetVertexColor((a[1] + c[1]) / 2, (a[2] + c[2]) / 2, (a[3] + c[3]) / 2, 1) end
    end
    local function swatch(xo, key, paint)
        local sw = CreateFrame("Button", nil, cur)
        sw:SetSize(SW_W, SW_H)
        sw:SetPoint("TOPLEFT", UI_PAD + xo, y)
        local ring = sw:CreateTexture(nil, "BACKGROUND")
        ring:SetPoint("TOPLEFT", -2, 2)
        ring:SetPoint("BOTTOMRIGHT", 2, -2)
        ring:SetColorTexture(1, 1, 1, 1)
        local edge = sw:CreateTexture(nil, "BORDER")
        edge:SetAllPoints()
        edge:SetColorTexture(0, 0, 0, 1)
        sw:SetScript("OnClick", function() setOpt("color", key); refreshWidgets() end)
        sw:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(QF.colorName(key))
            GameTooltip:Show()
        end)
        sw:SetScript("OnLeave", function() GameTooltip:Hide() end)
        swatches[#swatches + 1] = { key = key, ring = ring }
        paint(sw)
    end
    local function onePair(a, c)
        return function(sw)
            local t = sw:CreateTexture(nil, "ARTWORK")
            t:SetPoint("TOPLEFT", 1, -1)
            t:SetPoint("BOTTOMRIGHT", -1, 1)
            t:SetTexture(SQUARE)
            gradient(t, a, c)
        end
    end
    local function label(text)
        local fl = cur:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fl:SetPoint("TOPLEFT", UI_PAD, y - 1)
        fl:SetWidth(LABEL_W - 4)
        fl:SetJustifyH("LEFT")
        fl:SetWordWrap(false)
        fl:SetText(text)
    end
    label("WoW")
    swatch(LABEL_W, "status", function(sw)
        -- The game's own threat colors: none, gaining, close to pulling, aggro.
        local cols = { { 0.7, 0.7, 0.7 }, { 1, 1, 0 }, { 1, 0.6, 0 }, { 1, 0, 0 } }
        local w = (SW_W - 2) / #cols
        for i, c in ipairs(cols) do
            local t = sw:CreateTexture(nil, "ARTWORK")
            t:SetPoint("TOPLEFT", 1 + (i - 1) * w, -1)
            t:SetSize(w, SW_H - 2)
            t:SetTexture(SQUARE)
            t:SetVertexColor(c[1], c[2], c[3], 1)
        end
    end)
    y = y - ROW_H
    label("Class")
    swatch(LABEL_W, "class", function(sw)
        local r, g, b = classColor()
        onePair({ r * 0.55, g * 0.55, b * 0.55 },
            { math.min(1, r * 1.15), math.min(1, g * 1.15), math.min(1, b * 1.15) })(sw)
    end)
    y = y - ROW_H
    for _, set in ipairs(QF.ORDER) do
        label(QF.FAMILY_NAMES[set] or set)
        for i, key in ipairs(QF.MIXES[set]) do
            swatch(LABEL_W + (i - 1) * (SW_W + SW_GAP), key, onePair(QF.PALETTES[key][1], QF.PALETTES[key][2]))
        end
        y = y - ROW_H
    end
    y = y - 6
    widgets[#widgets + 1] = function()
        current:SetText("Colors: " .. QF.colorName(opt("color")))
        for _, sw in ipairs(swatches) do sw.ring:SetShown(sw.key == opt("color")) end
    end
    stepper("Brightness", "bright", 0.05, 0.3, 1, pct)

    local note = cur:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", UI_PAD, y - 2)
    note:SetWidth(UI_INNER)
    note:SetJustifyH("LEFT")
    note:SetWordWrap(true)
    note:SetText("While this window is open the bar shows a sample that sweeps up and down.")
    y = y - 30

    endPage("colors")

    local tallest = 0
    for _, h in pairs(heights) do tallest = math.max(tallest, h) end
    f:SetHeight(-PAGE_Y + tallest + UI_PAD)
    showPage(opt("tab") or "frames")
    f:SetScript("OnShow", function() refreshWidgets() refreshBar() end)
    f:SetScript("OnHide", function() refreshBar() end)
    if UISpecialFrames then table.insert(UISpecialFrames, f:GetName()) end
    f:Hide()
    FrameTrim_Window = f
    return f
end

local panel
local function togglePanel()
    panel = panel or buildPanel()
    panel:SetShown(not panel:IsShown())
end
function FrameTrim_OnCompartmentClick() togglePanel() end

-- An entry in Options > AddOns that opens the window.
local function registerSettings()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local c = CreateFrame("Frame")
    local t = c:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 16, -16)
    t:SetText("Frame Trim")
    local s = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8)
    s:SetText("The options open in their own window (also with /ft).")
    local b = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
    b:SetSize(200, 24)
    b:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, -12)
    b:SetText("Open Frame Trim")
    b:SetScript("OnClick", function()
        if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
        panel = panel or buildPanel()
        panel:Show()
    end)
    pcall(function()
        local cat = Settings.RegisterCanvasLayoutCategory(c, "Frame Trim")
        Settings.RegisterAddOnCategory(cat)
    end)
end

SLASH_FRAMETRIM1 = "/frametrim"
SLASH_FRAMETRIM2 = "/ft"
SLASH_FRAMETRIM3 = "/qf"
SlashCmdList.FRAMETRIM = togglePanel

-- Fade the player frame out when out of combat ------------------------------
-- Full opacity while in combat, with a target, hurt (health or power below full),
-- casting, mouse over the frame, or with the settings window open.
local fader, fadeNow = nil, 1
-- In combat the game can hand back "secret" numbers that addon code must not
-- compare, so every check here is guarded and a secret value counts as "no".
local function plain(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end
local function try(fn, ...)
    local ok, r = pcall(fn, ...)
    if ok and plain(r) then return r end
end
-- Health/mana can be secret in combat: then "hurt" falls back to "health or mana
-- changed in the last 3 seconds" (the regen ticks), from events.
local healthAt, manaAt, casting = 0, 0, false
local HURT_WINDOW = 3
local function notFull(cur, max, changedAt)
    local c, m = try(cur, "player"), try(max, "player")
    if type(c) == "number" and type(m) == "number" then return c < m end
    return GetTime() < changedAt + HURT_WINDOW
end
local function wantFull()
    if try(UnitAffectingCombat, "player") or casting then return true end
    if opt("fadeTarget") and UnitExists("target") then return true end
    if opt("fadeHurt") then
        if notFull(UnitHealth, UnitHealthMax, healthAt) then return true end
        -- Rage and energy rest at their own levels, so only watch mana.
        if try(UnitPowerType, "player") == 0 and notFull(UnitPower, UnitPowerMax, manaAt) then return true end
    end
    if PlayerFrame then
        local ok, over = pcall(PlayerFrame.IsMouseOver, PlayerFrame)
        if ok and over == true then return true end
    end
    local win = FrameTrim_Window
    return win and win:IsShown() or false
end

local fadeEvents
local function startFadeEvents()
    if fadeEvents then return end
    fadeEvents = CreateFrame("Frame")
    fadeEvents:RegisterUnitEvent("UNIT_HEALTH", "player")
    fadeEvents:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START" }) do
        fadeEvents:RegisterUnitEvent(e, "player")
    end
    for _, e in ipairs({ "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
        "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_SUCCEEDED" }) do
        fadeEvents:RegisterUnitEvent(e, "player")
    end
    fadeEvents:SetScript("OnEvent", function(_, event, _, _, _)
        if event == "UNIT_HEALTH" then healthAt = GetTime()
        elseif event == "UNIT_POWER_UPDATE" then manaAt = GetTime()
        elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then casting = true
        elseif event ~= "UNIT_SPELLCAST_SUCCEEDED" then casting = false end
    end)
end

function applyFade()
    if not PlayerFrame then return end
    startFadeEvents()
    if not fader then
        fader = CreateFrame("Frame")
        local t = 0
        fader:SetScript("OnUpdate", function(_, dt)
            t = t + dt
            if opt("fadePlayer") then
                local goal = wantFull() and 1 or opt("fadeAlpha")
                local cur = try(PlayerFrame.GetAlpha, PlayerFrame)
                if cur and math.abs(cur - fadeNow) > 0.01 then PlayerFrame:SetAlpha(fadeNow) end
                if fadeNow ~= goal then
                    -- Fade in quickly, out slowly.
                    local step = dt * (goal > fadeNow and 4 or 1.2)
                    fadeNow = goal > fadeNow and math.min(goal, fadeNow + step) or math.max(goal, fadeNow - step)
                    PlayerFrame:SetAlpha(fadeNow)
                end
            elseif fadeNow ~= 1 then
                fadeNow = 1
                PlayerFrame:SetAlpha(1)
            end
        end)
    end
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
    -- The round badge behind the target's level, and the skull for a high-level mob.
    keepHidden(tmain and tmain.LevelBackgroundCircle, "hideTLevel", true)
    local tctx = TargetFrame and TargetFrame.TargetFrameContent
        and TargetFrame.TargetFrameContent.TargetFrameContentContextual
    keepHidden(tctx and tctx.HighLevelTexture, "hideTLevel", true)
    buildBar()
    applyNumBox()
    refreshBar()
    registerSettings()
    applyFade()
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_TARGET_CHANGED")
f:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE")
f:RegisterEvent("UNIT_THREAT_LIST_UPDATE")
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then setup() else applyNumBox() updateBar() end
end)
