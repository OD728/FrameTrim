-- Quiet Frame: hides your name and level (with the round badge behind the
-- level) on the player frame, and your pet's name. Nothing else is changed;
-- target and focus keep theirs.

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

local function setup()
    keepHidden(PlayerName)
    keepHidden(PlayerLevelText)
    keepHidden(PetName)
    local main = PlayerFrame and PlayerFrame.PlayerFrameContent
        and PlayerFrame.PlayerFrameContent.PlayerFrameContentMain
    keepHidden(main and main.LevelBackgroundCircle, true)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", setup)
