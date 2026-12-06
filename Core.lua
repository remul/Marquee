local addonName, ns = ...
local L = ns.L

ns.TITLE = "Marquee"
-- Path to the addon's own textures, e.g. ns.MEDIA .. "Icon".
ns.MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"

-- Defaults are copied into the saved variables on first load and whenever new keys are added.
local DEFAULTS = {
    debug = false,
    -- Filters of the Titles list: expansions (0 = Classic) and activities that are hidden,
    -- [key] = true (see Titles).
    hiddenExpansions = {},
    hiddenActivities = {},
    -- Favourite titles shared by the account's characters, shown first in the Titles list:
    -- [titleID] = true.
    favoriteTitles = {},
    -- Titles hidden from the lists and from Random (right-click a title, Hide): [titleID] = true.
    hiddenTitles = {},
    -- What happens when the game puts on an outfit by itself (see SituationTitles): wear its title
    -- with the next "click", "ask" to wear it, or "off".
    situationTitles = "click",
    -- The order of the titles in the lists (see Titles.Sort): "name", "expansion" or "activity".
    titleSort = "name",
}

local CHAR_DEFAULTS = {
    -- The title to wear with each transmog outfit (outfits are per character): [outfitID] = a
    -- title's ID, or Titles.NO_TITLE / RANDOM / RANDOM_FAVORITE. Outfits without one leave the title.
    outfitTitles = {},
    -- This character's own favourite titles, used instead of the shared ones while
    -- ownFavorites is on (switched in the gear menu above the Titles list).
    ownFavorites = false,
    favoriteTitles = {},
    -- The outfit last seen worn (activeOutfitID, nil until then), to tell when the game puts on
    -- another one (see SituationTitles).
    -- The title worn before the current one (previousTitle: a title's ID or Titles.NO_TITLE, nil
    -- until the title first changes), for Previous title (see Titles.SetupPrevious).
}

local function ApplyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if target[key] == nil then
            target[key] = type(value) == "table" and CopyTable(value) or value
        elseif type(value) == "table" and type(target[key]) == "table" then
            ApplyDefaults(target[key], value)
        end
    end
end

-- The divider line of Blizzard's own Settings panel (thin, fading out at both ends), as in Lineup.
local DIVIDER_ATLAS = "Options_HorizontalDivider"
local DIVIDER_INFO = C_Texture.GetAtlasInfo(DIVIDER_ATLAS)

-- Makes texture a divider line and returns its thickness; the caller sets the length. Without the
-- atlas it's a thin gold line.
function ns.SetDividerTexture(texture)
    if not DIVIDER_INFO then
        texture:SetColorTexture(1, 0.82, 0, 0.5)
        return 1
    end
    texture:SetAtlas(DIVIDER_ATLAS)
    return DIVIDER_INFO.height
end

-- Rounded card textures (see tools/generate_rounded_textures.py): white, tinted with
-- SetVertexColor, and drawn as nine-slices so the corners keep their size at any card size.
local ROUNDED_FILL = ns.MEDIA .. "RoundedFill"
local ROUNDED_BORDER = ns.MEDIA .. "RoundedBorder"
local ROUNDED_MARGIN = 10

-- A rounded rectangle filling parent (or, with border, its outline), colored r, g, b, a.
local function CreateRoundedTexture(parent, layer, subLevel, r, g, b, a, border)
    local texture = parent:CreateTexture(nil, layer, nil, subLevel)
    texture:SetTexture(border and ROUNDED_BORDER or ROUNDED_FILL)
    texture:SetTextureSliceMargins(ROUNDED_MARGIN, ROUNDED_MARGIN, ROUNDED_MARGIN, ROUNDED_MARGIN)
    texture:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    texture:SetVertexColor(r, g, b, a)
    texture:SetAllPoints()
    return texture
end

-- Cards (the title rows), as in Lineup: a lightly warm fill with a muted bronze outline, to stand
-- out from the inset's dark background in the colours of Blizzard's frames. The outline brightens
-- while hovered; a gold outline marks the chosen title.
local CARD_FILL = CreateColor(0.40, 0.36, 0.30)
local CARD_FILL_ALPHA = 0.22
local CARD_OUTLINE = CreateColor(0.62, 0.56, 0.46)
local CARD_OUTLINE_ALPHA, CARD_OUTLINE_HOVER_ALPHA = 0.45, 0.85

function ns.CreateCardFill(parent)
    local r, g, b = CARD_FILL:GetRGB()
    return CreateRoundedTexture(parent, "BACKGROUND", 0, r, g, b, CARD_FILL_ALPHA)
end

function ns.CreateCardOutline(parent)
    local r, g, b = CARD_OUTLINE:GetRGB()
    return CreateRoundedTexture(parent, "BORDER", -1, r, g, b, CARD_OUTLINE_ALPHA, true)
end

-- Colours a card outline: gold while active, otherwise the plain one, brighter while hovered.
function ns.UpdateCardOutline(outline, active, hovered)
    if active then
        outline:SetVertexColor(1, 0.82, 0, 0.9)
    else
        outline:SetVertexColor(CARD_OUTLINE.r, CARD_OUTLINE.g, CARD_OUTLINE.b,
            hovered and CARD_OUTLINE_HOVER_ALPHA or CARD_OUTLINE_ALPHA)
    end
end

function ns:Print(...)
    print("|cff33ff99" .. ns.TITLE .. "|r:", ...)
end

-- With the time (GetTime), so the order and timing of events can be read from the chat.
function ns:Debug(...)
    if self.db and self.db.debug then
        self:Print(format("|cff888888[debug %.2f]|r", GetTime()), ...)
    end
end

-- Event dispatch: ns:RegisterEvent("EVENT_NAME", callback) calls callback(...) when it fires.
-- Without a callback, ns:EVENT_NAME(...) is called. An event can have several callbacks.
local frame = CreateFrame("Frame")
-- [event] = { { key = callback or METHOD, run = function(...) } }. Lists are replaced, not changed
-- in place, so a callback can unregister itself while the event is being dispatched.
local callbacks = {}
local METHOD = {} -- key for the ns:EVENT_NAME handler

frame:SetScript("OnEvent", function(_, event, ...)
    local list = callbacks[event]
    if list then
        for _, entry in ipairs(list) do
            entry.run(...)
        end
    end
end)

local function AddCallback(event, callback)
    local list = CopyTable(callbacks[event] or {}, true)
    tinsert(list, {
        key = callback or METHOD,
        run = callback or function(...)
            -- Calls the ns:EVENT_NAME handler; the IDE can't tell which method that is.
            ---@diagnostic disable-next-line: param-type-mismatch
            ns[event](ns, ...)
        end,
    })
    callbacks[event] = list
end

function ns:RegisterEvent(event, callback)
    AddCallback(event, callback)
    frame:RegisterEvent(event)
end

-- Removes the callback given to RegisterEvent (without one: the ns:EVENT_NAME handler). Other
-- callbacks for the event keep running.
function ns:UnregisterEvent(event, callback)
    local key = callback or METHOD
    local list = {}
    for _, entry in ipairs(callbacks[event] or {}) do
        if entry.key ~= key then
            list[#list + 1] = entry
        end
    end
    if #list > 0 then
        callbacks[event] = list
    else
        callbacks[event] = nil
        frame:UnregisterEvent(event)
    end
end

-- The Titles list is the second sidebar tab of the Character window (see PAPERDOLL_SIDEBARS).
local TITLES_SIDEBAR = 2

-- Opens the Character window on its Titles list (or just the window, where it has none).
function ns.OpenTitles()
    ToggleCharacter("PaperDollFrame", true)
    if ns.Client.HasTitleList() and PaperDollFrame_SetSidebar then
        PaperDollFrame_SetSidebar(nil, TITLES_SIDEBAR)
    end
end

-- Wears a random title (or favourite) and says which, or why there's none. Needs a click or key
-- press (see Titles.WearRandom).
function ns.WearRandomTitle(favoritesOnly)
    local titleID = ns.Titles.WearRandom(favoritesOnly)
    if titleID then
        ns:Print(format(L["Your title is now %s."], ns.Titles.GetChoiceName(titleID)))
    elseif favoritesOnly then
        ns:Print(L["None of your titles is a favorite yet: click a title's star in the Titles list."])
    else
        ns:Print(L["You don't have any titles yet."])
    end
end

-- Wears the title worn before the current one and says which, or that there's none. Needs a click
-- or key press (see Titles.WearPrevious).
function ns.WearPreviousTitle()
    local titleID = ns.Titles.WearPrevious()
    if titleID then
        ns:Print(format(L["Your title is now %s."], ns.Titles.GetChoiceName(titleID)))
    else
        ns:Print(L["You have no previous title to go back to."])
    end
end

-- Lifecycle
function ns:ADDON_LOADED(loadedName)
    if loadedName ~= addonName then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")

    MarqueeDB = MarqueeDB or {}
    MarqueeCharDB = MarqueeCharDB or {}
    ApplyDefaults(MarqueeDB, DEFAULTS)
    ApplyDefaults(MarqueeCharDB, CHAR_DEFAULTS)
    self.db = MarqueeDB
    self.charDb = MarqueeCharDB
    ns.Options:Setup()
    -- The title worn before each change, once the character's title is known.
    if ns.Client.hasTitles then
        EventUtil.ContinueOnPlayerLogin(ns.Titles.SetupPrevious)
    end

    -- The Character window comes with Blizzard_UIPanels_Game; Marquee adds to its Titles list
    -- where the game has one (see Client).
    EventUtil.ContinueOnAddOnLoaded("Blizzard_UIPanels_Game", function()
        if ns.Client.HasTitleList() then
            ns.TitlesPane:Setup()
        end
    end)
    -- Titles for transmog outfits, where the game has Retail's outfits. The transmog window is
    -- loaded when it's first opened.
    if ns.Client.hasOutfits then
        ns.Outfits:Setup()
        ns.SituationTitles:Setup()
        EventUtil.ContinueOnAddOnLoaded("Blizzard_Transmog", function()
            if TransmogFrame and TransmogFrame.CharacterPreview then
                ns.OutfitPicker:Setup()
            end
        end)
    end
end

ns:RegisterEvent("ADDON_LOADED")

-- Global so the TOC's AddonCompartmentFunc can find it.
_G.Marquee_OnAddonCompartmentClick = function()
    ns.OpenTitles()
end

-- Key bindings (see Bindings.xml), in Marquee's own section of Options > Keybindings, as in
-- Lineup Trade. A key press is what wearing a title needs (see Titles.WearRandom). The functions
-- are global for Bindings.xml.
_G.BINDING_CATEGORY_MARQUEE = ns.TITLE
_G.BINDING_NAME_MARQUEE_OPEN_TITLES = L["Open your titles"]
_G.BINDING_NAME_MARQUEE_RANDOM_TITLE = L["Wear a random title"]
_G.BINDING_NAME_MARQUEE_RANDOM_FAVORITE = L["Wear a random favorite title"]
_G.BINDING_NAME_MARQUEE_PREVIOUS_TITLE = L["Wear the previous title"]

_G.Marquee_OpenTitles = function()
    ns:Debug("Key binding: open titles")
    ns.OpenTitles()
end

_G.Marquee_WearRandomTitle = function()
    ns:Debug("Key binding: random title")
    ns.WearRandomTitle(false)
end

_G.Marquee_WearRandomFavorite = function()
    ns:Debug("Key binding: random favorite")
    ns.WearRandomTitle(true)
end

_G.Marquee_WearPreviousTitle = function()
    ns:Debug("Key binding: previous title")
    ns.WearPreviousTitle()
end

-- Slash commands
SLASH_MARQUEE1 = "/marquee"

SlashCmdList.MARQUEE = function(msg)
    local cmd = strtrim(msg or ""):lower()

    if cmd == "" then
        ns.OpenTitles()
    elseif cmd == "random" then
        ns.WearRandomTitle(false)
    elseif cmd:match("^random%s+fav") then
        ns.WearRandomTitle(true)
    elseif cmd == "previous" then
        ns.WearPreviousTitle()
    elseif cmd == "debug" then
        ns.db.debug = not ns.db.debug
        ns:Print(L["Debug"], ns.db.debug and L["enabled"] or L["disabled"])
    -- The developer commands (status, untagged, test), only in a development copy (see
    -- Debug/Test.lua).
    elseif not (ns.Test and ns.Test.HandleCommand(cmd)) then
        ns:Print(L["Commands:"])
        print(L["  /marquee - open your titles"])
        print(L["  /marquee random - wear a random title"])
        print(L["  /marquee random favorite - wear a random favorite title"])
        print(L["  /marquee previous - wear the previous title"])
        print(L["  /marquee debug - toggle debug output"])
        if ns.Test then
            ns.Test.PrintHelp()
        end
    end
end
