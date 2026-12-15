-- Quiet Frame: hides your name and level (with the round badge behind the
-- level) on the player frame, and your pet's name. Optionally shows your
-- threat on the target as a colored ring around the target portrait (plus the
-- % under it) and hides the default threat box. Nothing else is changed.

local DEFAULTS = { threat = true, threatText = true }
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

-- Threat on the target portrait ---------------------------------------------
local ring, pctText, numBox, applyNumBox
-- Finds a child/region of the target frame by the key it is stored under
-- (parentKey) or its global name, so it works with either frame layout.
local function findIn(root, matcher, wantType)
    local seen = {}
    local function walk(obj, depth)
        if type(obj) ~= "table" or seen[obj] or depth > 4 then return end
        seen[obj] = true
        for k, v in pairs(obj) do
            if type(k) == "string" and type(v) == "table" and v.GetObjectType then
                if matcher(k:lower()) and (not wantType or v:GetObjectType() == wantType) then
                    return v
                end
                local r = walk(v, depth + 1)
                if r then return r end
            end
        end
    end
    return walk(root, 0)
end

local function targetPortrait()
    if not TargetFrame then return end
    -- Retail-style layout (also what mUI restyles): TargetFrameContainer.Portrait
    local cont = TargetFrame.TargetFrameContainer
    if cont and cont.Portrait then return cont.Portrait end
    local p = TargetFramePortrait
    if p and p.GetObjectType and p:GetObjectType() == "Texture" then return p end
    return findIn(TargetFrame, function(k) return k:find("portrait", 1, true) and not k:find("mask", 1, true) end, "Texture")
end

local function findNumBox()
    if TargetFrameNumericalThreat then return TargetFrameNumericalThreat end
    if TargetFrame and TargetFrame.threatNumericIndicator then return TargetFrame.threatNumericIndicator end
    return TargetFrame and findIn(TargetFrame, function(k)
        return k:find("numericalthreat", 1, true) or k:find("threatnumeric", 1, true)
    end)
end

local function buildThreat()
    if ring or not TargetFrame then return end
    local portrait = targetPortrait()
    if not portrait then return end
    ring = CreateFrame("Frame", nil, TargetFrame)
    ring:SetFrameLevel(math.max(0, TargetFrame:GetFrameLevel()))
    local size = math.min(portrait:GetWidth(), portrait:GetHeight())
    if not size or size < 20 or size > 100 then size = 58 end
    ring:SetSize(size, size)
    ring:SetPoint("CENTER", portrait, "CENTER")
    ring.tex = ring:CreateTexture(nil, "BACKGROUND", nil, -8)
    ring.tex:SetTexture("Interface\\Buttons\\WHITE8X8")
    ring.tex:SetPoint("TOPLEFT", -4, 4)
    ring.tex:SetPoint("BOTTOMRIGHT", 4, -4)
    if ring.CreateMaskTexture then
        local mask = ring:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask",
            "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(ring.tex)
        ring.tex:AddMaskTexture(mask)
    end
    ring:Hide()
    local tf = CreateFrame("Frame", nil, TargetFrame)
    tf:SetFrameLevel(TargetFrame:GetFrameLevel() + 20)
    tf:SetAllPoints(ring)
    pctText = tf:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    pctText:SetPoint("TOP", ring, "BOTTOM", 0, -2)
    pctText:SetShadowOffset(1, -1)
end

local function updateThreat()
    if not ring then buildThreat() end
    if not ring then return end
    applyNumBox()
    local shown
    if opt("threat") and UnitExists("target") and UnitCanAttack("player", "target") then
        local isTanking, status, pct = UnitDetailedThreatSituation("player", "target")
        status = status or UnitThreatSituation("player", "target") or 0
        if status > 0 then
            local r, g, b = 1, 1, 0
            if GetThreatStatusColor then r, g, b = GetThreatStatusColor(status) end
            ring.tex:SetVertexColor(r, g, b, 1)
            ring:Show()
            if opt("threatText") and pct then
                pctText:SetText(format("%d%%", pct))
                pctText:SetTextColor(r, g, b)
            else
                pctText:SetText("")
            end
            shown = true
        end
    end
    if not shown then
        ring:Hide()
        pctText:SetText("")
    end
end

function applyNumBox()
    numBox = numBox or findNumBox()
    if not numBox then return end
    if opt("threat") then
        if not numBox.qfHooked then
            numBox.qfHooked = true
            hooksecurefunc(numBox, "Show", function(self)
                if opt("threat") then self:Hide() end
            end)
            hooksecurefunc(numBox, "SetShown", function(self, v)
                if v and opt("threat") then self:Hide() end
            end)
        end
        numBox:Hide()
    end
end

-- Options -------------------------------------------------------------------
local function buildOptions()
    local panel = CreateFrame("Frame")
    panel.name = "Quiet Frame"
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("|cffcca3ffQuiet Frame|r")
    local y = -50
    local function check(key, label)
        local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        cb:SetPoint("TOPLEFT", 16, y)
        y = y - 30
        cb.text = cb.text or cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        cb.text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
        cb.text:SetText(label)
        cb:SetChecked(opt(key))
        cb:SetScript("OnClick", function(self)
            QuietFrameDB = QuietFrameDB or {}
            QuietFrameDB[key] = self:GetChecked() and true or false
            applyNumBox()
            if not opt("threat") and TargetFrameNumericalThreat then
                -- default box returns by itself on the next threat update
            end
            updateThreat()
        end)
    end
    check("threat", "Show threat as a colored ring around the target portrait (hides the default threat box)")
    check("threatText", "Show the threat % under the target portrait")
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
    buildThreat()
    applyNumBox()
    buildOptions()
    if not ring then print("|cffcca3ffQuiet Frame:|r target portrait not found, threat ring disabled.") end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_TARGET_CHANGED")
f:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE")
f:RegisterEvent("UNIT_THREAT_LIST_UPDATE")
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then setup() else updateThreat() end
end)
