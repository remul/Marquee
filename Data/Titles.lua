local _, ns = ...
local L = ns.L

-- Each title's expansion and activity (from Data/TitleData.lua), and the filters that pick titles
-- by them.
local Titles = {}
ns.Titles = Titles

-- Expansions by their number (0 = Classic), as in the game's EXPANSION_NAME0, 1, ...: as many as
-- the data knows, or the game has (1 in WoW Forever, see Client).
Titles.NUM_EXPANSIONS = ns.Client.GetNumExpansions(12)

function Titles.GetExpansionName(expansion)
    return _G["EXPANSION_NAME" .. expansion] or format("%s %d", EXPANSION_FILTER_TEXT or "Expansion", expansion)
end

-- Activities in menu order (the keys used in TitleData.lua). Labels are Blizzard's own text where
-- it has one; the others use the names of Blizzard's achievement categories (see Locales).
local ALL_ACTIVITIES = {
    "raid", "dungeon", "delves", "pvp", "worldEvents", "reputation", "quests", "exploration",
    "professions", "petBattles", "skyriding", "collections", "features", "featsOfStrength", "other",
}
-- The expansion that brought an activity, for games without it (WoW Forever has only the first):
-- Pet Battles (Mists of Pandaria), Skyriding (Dragonflight), Delves (The War Within), and the
-- expansions' own features (Legion's order halls and later).
local ACTIVITY_EXPANSIONS = { petBattles = 4, features = 6, skyriding = 9, delves = 10 }

-- The activities this game has.
Titles.ACTIVITIES = {}
for _, activity in ipairs(ALL_ACTIVITIES) do
    if (ACTIVITY_EXPANSIONS[activity] or 0) < Titles.NUM_EXPANSIONS then
        Titles.ACTIVITIES[#Titles.ACTIVITIES + 1] = activity
    end
end

local ACTIVITY_LABELS = {
    raid = function() return RAIDS end,
    dungeon = function() return DUNGEONS end,
    delves = function() return DELVES_LABEL end,
    pvp = function() return PVP end,
    worldEvents = function() return L["World Events"] end,
    reputation = function() return REPUTATION end,
    quests = function() return QUESTS_LABEL end,
    exploration = function() return L["Exploration"] end,
    professions = function() return TRADE_SKILLS end,
    petBattles = function() return L["Pet Battles"] end,
    skyriding = function() return MOUNT_JOURNAL_FILTER_DRAGONRIDING end,
    collections = function() return L["Collections"] end,
    features = function() return L["Expansion Features"] end,
    featsOfStrength = function() return L["Feats of Strength"] end,
    other = function() return OTHER end,
}

-- English names for Blizzard's labels a game doesn't have (see Client).
local ACTIVITY_FALLBACKS = {
    raid = "Raids", dungeon = "Dungeons", delves = "Delves", pvp = "PvP", reputation = "Reputation",
    quests = "Quests", professions = "Professions", skyriding = "Skyriding", other = "Other",
}

function Titles.GetActivityName(activity)
    return ACTIVITY_LABELS[activity]() or ACTIVITY_FALLBACKS[activity] or activity
end

-- The highest title ID the data knows. Titles get their IDs in the order they're added, so a higher
-- one came with a patch after the data was made: from the newest expansion.
local lastKnownTitleID = 0
for titleID in pairs(ns.TitleData.titles) do
    lastKnownTitleID = math.max(lastKnownTitleID, titleID)
end

-- A title's expansion (nil if the data doesn't know it and it isn't newer than the data) and
-- activity ("other" if unknown).
function Titles.GetTags(titleID)
    local tags = ns.TitleData.titles[titleID]
    if tags then
        return tags[1], tags[2]
    end
    if titleID > lastKnownTitleID then
        return Titles.NUM_EXPANSIONS - 1, "other"
    end
    return nil, "other"
end

-- Filters: expansions and activities that are hidden ([key] = true), saved for the account. Titles
-- without an expansion (see GetTags) are only hidden by the activity filter.
function Titles.IsExpansionShown(expansion)
    return not ns.db.hiddenExpansions[expansion]
end

function Titles.SetExpansionShown(expansion, shown)
    ns.db.hiddenExpansions[expansion] = not shown or nil
end

function Titles.IsActivityShown(activity)
    return not ns.db.hiddenActivities[activity]
end

function Titles.SetActivityShown(activity, shown)
    ns.db.hiddenActivities[activity] = not shown or nil
end

function Titles.SetAllExpansionsShown(shown)
    for expansion = 0, Titles.NUM_EXPANSIONS - 1 do
        Titles.SetExpansionShown(expansion, shown)
    end
end

function Titles.SetAllActivitiesShown(shown)
    for _, activity in ipairs(Titles.ACTIVITIES) do
        Titles.SetActivityShown(activity, shown)
    end
end

-- Hidden titles (see Core's hiddenTitles), and which titles the lists show for them: not the
-- hidden ones (HIDE_HIDDEN, the default), only them, or all. Not saved, so the lists always start
-- without the titles you hid.
Titles.HIDE_HIDDEN = "hide"
Titles.ONLY_HIDDEN = "only"
Titles.ALL_TITLES = "all"
local hiddenMode = Titles.HIDE_HIDDEN

function Titles.IsHidden(titleID)
    return ns.db.hiddenTitles[titleID] == true
end

function Titles.SetHidden(titleID, hidden)
    ns.db.hiddenTitles[titleID] = hidden or nil
end

function Titles.GetHiddenMode()
    return hiddenMode
end

function Titles.SetHiddenMode(mode)
    hiddenMode = mode
end

-- True if the lists show the title, as far as hidden titles go.
function Titles.PassesHidden(titleID)
    if hiddenMode == Titles.ALL_TITLES then
        return true
    end
    return Titles.IsHidden(titleID) == (hiddenMode == Titles.ONLY_HIDDEN)
end

-- True while any filter hides something, or hidden titles show.
function Titles.IsFiltered()
    return next(ns.db.hiddenExpansions) ~= nil or next(ns.db.hiddenActivities) ~= nil
        or hiddenMode ~= Titles.HIDE_HIDDEN
end

function Titles.ResetFilters()
    wipe(ns.db.hiddenExpansions)
    wipe(ns.db.hiddenActivities)
    hiddenMode = Titles.HIDE_HIDDEN
end

-- Orders of the titles in the lists, chosen in the gear menu above the Titles list: by name (as
-- Blizzard's list), by expansion (newest first, as in the Filter menu) or by activity (in the
-- Filter menu's order). Titles with the same expansion or activity are sorted by name.
Titles.SORT_NAME = "name"
Titles.SORT_EXPANSION = "expansion"
Titles.SORT_ACTIVITY = "activity"

local activityOrder = tInvert(Titles.ACTIVITIES)

-- A title's place in the chosen order, before its name: higher expansions first (titles without
-- one count as the newest), activities by their menu order.
local function GetSortKey(titleID, sort)
    local expansion, activity = Titles.GetTags(titleID)
    if sort == Titles.SORT_EXPANSION then
        return -(expansion or Titles.NUM_EXPANSIONS)
    elseif sort == Titles.SORT_ACTIVITY then
        return activityOrder[activity] or #Titles.ACTIVITIES
    end
    return 0
end

function Titles.GetSort()
    local sort = ns.db.titleSort
    if sort == Titles.SORT_EXPANSION or sort == Titles.SORT_ACTIVITY then
        return sort
    end
    return Titles.SORT_NAME
end

function Titles.SetSort(sort)
    ns.db.titleSort = sort
end

-- The group of titles without an expansion, while sorted by expansion.
local NO_EXPANSION = "none"

-- The group a title is in for the chosen order: its expansion (NO_EXPANSION without one) or its
-- activity. Nil while sorted by name, which has no groups.
function Titles.GetGroup(titleID)
    local sort = Titles.GetSort()
    if sort == Titles.SORT_NAME then
        return nil
    end
    local expansion, activity = Titles.GetTags(titleID)
    if sort == Titles.SORT_EXPANSION then
        return expansion or NO_EXPANSION
    end
    return activity
end

-- A group's name (see GetGroup): the expansion's or activity's.
function Titles.GetGroupName(group)
    if group == NO_EXPANSION then
        return UNKNOWN
    elseif type(group) == "number" then
        return Titles.GetExpansionName(group)
    end
    return Titles.GetActivityName(group)
end

-- Sorts titles ({ id, name } each) in the chosen order.
function Titles.Sort(titles)
    local sort = Titles.GetSort()
    local keys = {}
    for _, title in ipairs(titles) do
        keys[title] = GetSortKey(title.id, sort)
    end
    table.sort(titles, function(a, b)
        if keys[a] ~= keys[b] then
            return keys[a] < keys[b]
        end
        return a.name < b.name
    end)
end

-- Lowercase names, so typing in a search doesn't lowercase every title, expansion and activity
-- again: [name] = lowercase.
local lowerNames = {}

local function Contains(name, search)
    local lower = lowerNames[name]
    if not lower then
        lower = name:lower()
        lowerNames[name] = lower
    end
    return lower:find(search, 1, true) ~= nil
end

-- True if the title's name contains the (lowercase) search.
Titles.NameMatches = Contains

-- Whether each expansion's and activity's name contains the search, worked out once per search
-- rather than for every title: [expansion or activity] = true or false.
local tagSearch, tagMatches = nil, {}

local function TagMatches(tag, getName, search)
    if search ~= tagSearch then
        tagSearch = search
        wipe(tagMatches)
    end
    local matches = tagMatches[tag]
    if matches == nil then
        matches = Contains(getName(tag), search)
        tagMatches[tag] = matches
    end
    return matches
end

-- True if the title passes the filters: its expansion, its activity and hidden titles.
function Titles.PassesFilters(titleID)
    if not Titles.PassesHidden(titleID) then
        return false
    end
    local expansion, activity = Titles.GetTags(titleID)
    if expansion and not Titles.IsExpansionShown(expansion) then
        return false
    end
    return Titles.IsActivityShown(activity)
end

-- True if the title's name, expansion or activity contains the (lowercase) search: "legion" finds
-- Legion's titles, "pvp" the PvP ones. Every title matches an empty search.
function Titles.MatchesSearch(titleID, name, search)
    if search == "" or Contains(name, search) then
        return true
    end
    local expansion, activity = Titles.GetTags(titleID)
    return (expansion and TagMatches(expansion, Titles.GetExpansionName, search))
        or TagMatches(activity, Titles.GetActivityName, search)
end

-- Favourite titles, shown first in the list ([titleID] = true): shared by the account's characters,
-- or, for a character that switched to its own, that character's. Both lists are kept.
local function GetFavorites()
    return ns.charDb.ownFavorites and ns.charDb.favoriteTitles or ns.db.favoriteTitles
end

---@return boolean
function Titles.HasOwnFavorites()
    return ns.charDb.ownFavorites == true
end

function Titles.SetOwnFavorites(own)
    ns.charDb.ownFavorites = own
end

function Titles.IsFavorite(titleID)
    return GetFavorites()[titleID] == true
end

function Titles.SetFavorite(titleID, favorite)
    GetFavorites()[titleID] = favorite or nil
end

-- Choices besides a title's ID, as Blizzard's "No Title" (-1) and Marquee's Random rows use them.
Titles.NO_TITLE = -1
Titles.RANDOM = -2
Titles.RANDOM_FAVORITE = -3
-- For the lists' last row while filters hide titles: reset them.
Titles.RESET_FILTERS = -4
-- For the Titles list's row that wears the title worn before (see GetPrevious).
Titles.PREVIOUS = -5
-- For outfits: keep the title worn.
Titles.KEEP = 0

-- The IDs of the titles this character has.
function Titles.GetKnownTitleIDs()
    local ids = {}
    for titleID = 1, GetNumTitles() do
        if IsTitleKnown(titleID) then
            local name, playerTitle = GetTitleName(titleID)
            if name and playerTitle then
                ids[#ids + 1] = titleID
            end
        end
    end
    return ids
end

-- The titles a random one is picked from (with favoritesOnly, the favourites), other than the one
-- worn now if there are others.
local function GetRandomChoices(favoritesOnly)
    local current = GetCurrentTitle()
    local choices, others = {}, {}
    for _, titleID in ipairs(Titles.GetKnownTitleIDs()) do
        if (not favoritesOnly or Titles.IsFavorite(titleID)) and not Titles.IsHidden(titleID) then
            tinsert(titleID == current and choices or others, titleID)
        end
    end
    return #others > 0 and others or choices
end

function Titles.HasRandomChoice(favoritesOnly)
    return #GetRandomChoices(favoritesOnly) > 0
end

-- Wears a random title of this character's (with favoritesOnly, a random favourite), other than
-- the one worn now if there's a choice. Setting a title needs a click or key press, so this must
-- run from one (a button, a slash command, a key binding). Returns the title's ID, or nil if
-- there's none to choose from.
function Titles.WearRandom(favoritesOnly)
    local choices = GetRandomChoices(favoritesOnly)
    if #choices == 0 then
        return nil
    end
    local titleID = choices[random(#choices)]
    SetCurrentTitle(titleID)
    return titleID
end

-- Wears a choice: a title's ID, NO_TITLE, RANDOM or RANDOM_FAVORITE. Needs a click or key press
-- (see WearRandom). Returns the title worn (NO_TITLE for none), or nil if there was none to wear.
function Titles.Wear(choice)
    if choice == Titles.RANDOM or choice == Titles.RANDOM_FAVORITE then
        return Titles.WearRandom(choice == Titles.RANDOM_FAVORITE)
    end
    if choice == Titles.NO_TITLE or IsTitleKnown(choice) then
        SetCurrentTitle(choice)
        return choice
    end
    return nil
end

-- The title worn now, as a choice: its ID, or NO_TITLE for none.
local function GetCurrentChoice()
    local current = GetCurrentTitle()
    return current > 0 and current or Titles.NO_TITLE
end

-- The title worn last seen (see SetupPrevious), to tell when it changes.
local lastTitle

-- Remembers the title worn before each change, for the character (ns.charDb.previousTitle): from
-- the Titles list, Random, an outfit, a key binding or another addon. Called once the player has
-- logged in.
function Titles.SetupPrevious()
    lastTitle = GetCurrentChoice()
    -- Blizzard's Titles list also learns of a new title this way.
    ns:RegisterEvent("UNIT_NAME_UPDATE", function(unit)
        if unit ~= "player" then
            return
        end
        local current = GetCurrentChoice()
        if current ~= lastTitle then
            ns:Debug("Title changed from", Titles.GetChoiceName(lastTitle), "to", Titles.GetChoiceName(current))
            ns.charDb.previousTitle = lastTitle
            lastTitle = current
            -- Blizzard redraws its Titles list for the event too, maybe before this ran, so the
            -- Previous title row is redrawn here.
            ns.TitleList.RefreshAll()
        end
    end)
end

-- The title worn before the current one (NO_TITLE for none), or nil: none yet, the same as now, or
-- one the character doesn't have anymore.
function Titles.GetPrevious()
    local previous = ns.charDb.previousTitle
    if type(previous) ~= "number" or previous == GetCurrentChoice() then
        return nil
    end
    if previous == Titles.NO_TITLE or IsTitleKnown(previous) then
        return previous
    end
    return nil
end

-- Wears the title worn before the current one; again, it swaps back. Needs a click or key press
-- (see WearRandom). Returns the title worn, or nil if there's no previous title.
function Titles.WearPrevious()
    local previous = Titles.GetPrevious()
    if previous then
        SetCurrentTitle(previous)
    end
    return previous
end

-- A choice's name: the title, "No Title", "Random", "Random Favorite", "Reset filters", or for
-- PREVIOUS the previous title's.
function Titles.GetChoiceName(choice)
    if choice == Titles.KEEP then
        return L["Don't change"]
    elseif choice == Titles.NO_TITLE then
        return PLAYER_TITLE_NONE
    elseif choice == Titles.RANDOM then
        return L["Random"]
    elseif choice == Titles.RANDOM_FAVORITE then
        return L["Random Favorite"]
    elseif choice == Titles.RESET_FILTERS then
        return L["Reset filters"]
    elseif choice == Titles.PREVIOUS then
        local previous = Titles.GetPrevious()
        return previous and Titles.GetChoiceName(previous) or "?"
    end
    local name = GetTitleName(choice)
    return name and strtrim(name) or "?"
end

