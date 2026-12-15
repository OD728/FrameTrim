-- Quiet Frame: hides your name and level (with the round badge behind the
-- level) on the player frame, and your pet's name. Optionally shows the
-- target's threat as a small colored bar with the % below the target frame
-- and hides the default threat box. Nothing else is changed.

local DEFAULTS = { threatBar = true }
local function opt(k)
    local db = QuietFrameDB
    if db == nil or db[k] == nil then return DEFAULTS[k] end
    return db[k]
end

-- Keeps a region invisible, whatever shows it again (Blizzard on level-up or
-- zoning, a UI theme recoloring it, ...).
local function keepHidden(region, alsoHide)
    if not region then return end
    local busy
    local function apply()
        if busy then return end
        busy = true
        region:SetAlpha(0)
        if alsoHide then region:Hide() end
        busy = false
    end
    hooksecurefunc(region, "SetAlpha", apply)
    hooksecurefunc(region, "Show", apply)
    if region.SetShown then hooksecurefunc(region, "SetShown", apply) end
    apply()
end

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
local function buildBar()
    if bar or not TargetFrame then return end
    bar = CreateFrame("StatusBar", nil, TargetFrame)
    bar:SetSize(110, 12)
    bar:SetPoint("TOP", TargetFrame, "BOTTOM", 0, 4)
    bar:SetFrameLevel(TargetFrame:GetFrameLevel() + 10)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0, 100)
    bar.bg = bar:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetAllPoints()
    bar.bg:SetColorTexture(0, 0, 0, 0.55)
    bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.text:SetPoint("CENTER", 0, 0)
    bar.text:SetShadowOffset(1, -1)
    bar:Hide()
end

local function updateBar()
    if not bar then return end
    if opt("threatBar") and UnitExists("target") and UnitCanAttack("player", "target")
        and not UnitIsDead("target") then
        local isTanking, status, pct = UnitDetailedThreatSituation("player", "target")
        status = status or UnitThreatSituation("player", "target")
        if status or pct then
            status = status or 0
            if not pct and isTanking then pct = 100 end
            pct = pct or 0
            local r, g, b = 0.7, 0.7, 0.7
            if GetThreatStatusColor then r, g, b = GetThreatStatusColor(status) end
            bar:SetValue(pct)
            bar:SetStatusBarColor(r, g, b)
            bar.text:SetText(format("%d%%", pct))
            bar:Show()
            return
        end
    end
    bar:Hide()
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
local function buildOptions()
    local panel = CreateFrame("Frame")
    panel.name = "Quiet Frame"
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("|cffcca3ffQuiet Frame|r")
    local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", 16, -50)
    cb.text = cb.text or cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    cb.text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    cb.text:SetText("Show threat as a small bar with % below the target frame (hides the default box)")
    cb:SetChecked(opt("threatBar"))
    cb:SetScript("OnClick", function(self)
        QuietFrameDB = QuietFrameDB or {}
        QuietFrameDB.threatBar = self:GetChecked() and true or false
        applyNumBox()
        updateBar()
    end)
    if Settings and Settings.RegisterCanvasLayoutCategory then
        local cat = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(cat)
        QuietFrame_Category = cat
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

SLASH_QUIETFRAME1 = "/quietframe"
SLASH_QUIETFRAME2 = "/qf"
SlashCmdList.QUIETFRAME = function()
    if Settings and Settings.OpenToCategory and QuietFrame_Category then
        Settings.OpenToCategory(QuietFrame_Category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory("Quiet Frame")
    end
end

local function setup()
    QuietFrameDB = QuietFrameDB or {}
    keepHidden(PlayerName)
    keepHidden(PlayerLevelText)
    keepHidden(PetName)
    local main = PlayerFrame and PlayerFrame.PlayerFrameContent
        and PlayerFrame.PlayerFrameContent.PlayerFrameContentMain
    keepHidden(main and main.LevelBackgroundCircle, true)
    buildBar()
    applyNumBox()
    updateBar()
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
