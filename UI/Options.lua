local _, ns = ...
local L = ns.L

-- Marquee's category in Blizzard's Options (AddOns tab), with the account's settings in ns.db,
-- grouped under section headers. Settings for one character are in the gear menu above the Titles
-- list instead (see TitlesPane). Debug messages are switched with /marquee debug.
local Options = {}
ns.Options = Options

local category, layout

local function Register(key, varType, label, default)
    return Settings.RegisterAddOnSetting(category, "Marquee_" .. key, key, ns.db, varType, label, default)
end

-- A dropdown; options is a list of { value, label, tooltip }. Returns the setting.
local function AddDropdown(key, label, default, options, tooltip)
    local setting = Register(key, Settings.VarType.String, label, default)
    Settings.CreateDropdown(category, setting, function()
        local container = Settings.CreateControlTextContainer()
        for _, option in ipairs(options) do
            container:Add(option[1], option[2], option[3])
        end
        return container:GetData()
    end, tooltip)
    return setting
end

local function AddSection(name)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(name))
end

-- The settings for outfit titles (see SituationTitles).
local function AddOutfitSettings()
    local SituationTitles = ns.SituationTitles
    AddSection(L["Outfit titles"])
    local situationTitles = AddDropdown("situationTitles", L["When the game changes your outfit"],
        SituationTitles.CLICK, {
            { SituationTitles.CLICK, L["On your next key or click"],
                L["Your next key press, or click on the game world or an action button, wears the outfit's title."] },
            { SituationTitles.ASK, L["Ask"], L["A prompt asks whether to wear the outfit's title."] },
            { SituationTitles.OFF, L["Don't change the title"],
                L["The title only changes when you put an outfit on yourself."] },
        }, L["In some situations the game puts on an outfit by itself (set in the transmog window). Addons can only change your title with a click or key press, so the outfit's title waits for one. Never in combat."])
    situationTitles:SetValueChangedCallback(SituationTitles.OnModeChanged)
end

-- Called once ns.db is loaded. All of the settings are for outfit titles, so there's no category
-- where the game doesn't have Retail's outfits (see Client).
function Options:Setup()
    if not ns.Client.hasOutfits then
        return
    end
    category, layout = Settings.RegisterVerticalLayoutCategory(ns.TITLE)
    AddOutfitSettings()
    Settings.RegisterAddOnCategory(category)
end

-- True if Marquee has a category in Blizzard's Options.
function Options:HasCategory()
    return category ~= nil
end

-- Blizzard's Options can't be opened in combat.
function Options:Open()
    if not category or InCombatLockdown() then
        return
    end
    Settings.OpenToCategory(category:GetID())
end
