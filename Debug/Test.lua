local addonName, ns = ...
local Titles = ns.Titles

-- Developer tools, only in a development copy: the TOC line is between #@debug@ markers and
-- .pkgmeta leaves the Debug folder out of release zips, as in Satellite. Commands:
-- - /marquee status: versions, what the client can do, and this character's titles and settings;
-- - /marquee untagged: this character's titles the data has no activity for, to add to the
--   generator's OVERRIDES (see tools/generate_title_data.py);
-- - /marquee test ...: things that are hard to do by hand (see PrintHelp).
-- Also the global Marquee (this addon's ns), for /dump and /tinspect. A developer tool, so its
-- messages aren't translated. See TESTING.md.
local Test = {}
ns.Test = Test
_G.Marquee = ns

-- How often each step runs for /marquee test perf (the redraw less: it draws frames).
local PERF_RUNS, PERF_REDRAWS = 100, 20

local function Line(label, value)
    print(format("  |cffffd100%s:|r %s", label, tostring(value)))
end

local function YesNo(value)
    return value and "yes" or "no"
end

local function Count(set)
    local count = 0
    for _ in pairs(set) do
        count = count + 1
    end
    return count
end

-- The names of the keys in set ([key] = true), from getName, or "none".
local function Names(set, getName)
    local names = {}
    for key in pairs(set) do
        names[#names + 1] = getName(key)
    end
    table.sort(names)
    return #names > 0 and table.concat(names, ", ") or "none"
end

local function GetOutfitName(outfitID)
    local info = C_TransmogOutfitInfo.GetOutfitInfo(outfitID)
    return info and info.name or "?"
end

-- The character's titles, { id, name } each, as the lists have them.
local function GetKnownTitles()
    local titles = {}
    for _, titleID in ipairs(Titles.GetKnownTitleIDs()) do
        titles[#titles + 1] = { id = titleID, name = Titles.GetChoiceName(titleID) }
    end
    return titles
end

-- /marquee status ------------------------------------------------------------------------------

local function PrintOutfitStatus()
    local activeID = C_TransmogOutfitInfo.GetActiveOutfitID()
    if ns.Client.IsSecret(activeID) then
        Line("Outfit worn", "hidden by the game")
    elseif activeID and activeID > 0 then
        Line("Outfit worn", format("%s (%d), title: %s", GetOutfitName(activeID), activeID,
            Titles.GetChoiceName(ns.Outfits.GetChoice(activeID))))
    else
        Line("Outfit worn", "none")
    end
    Line("Outfits with a title", Count(ns.charDb.outfitTitles))
    Line("When the game changes the outfit", ns.db.situationTitles)
    local pendingID, choice = ns.SituationTitles.GetPending()
    Line("Waiting to wear", pendingID and format("%s (outfit %d)", Titles.GetChoiceName(choice), pendingID)
        or "nothing")
end

local function PrintStatus()
    local version, build = GetBuildInfo()
    local gameBuild = version .. "." .. build
    local dataBuild = ns.TitleData.build
    local getMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    ns:Print("Status")
    Line("Marquee", getMetadata(addonName, "Version"))
    Line("Game build", gameBuild)
    Line("Title data", dataBuild ~= gameBuild
        and dataBuild .. " |cffff8000(another build: python3 tools/generate_title_data.py --check)|r" or dataBuild)
    Line("Client", format("titles %s, Titles list %s, outfits %s, %d expansions", YesNo(ns.Client.hasTitles),
        YesNo(ns.Client.HasTitleList()), YesNo(ns.Client.hasOutfits), Titles.NUM_EXPANSIONS))
    if not ns.Client.hasTitles then
        return
    end

    local current = GetCurrentTitle()
    Line("Titles", format("%d known, wearing: %s", #Titles.GetKnownTitleIDs(),
        current > 0 and Titles.GetChoiceName(current) or PLAYER_TITLE_NONE))
    local previous = Titles.GetPrevious()
    Line("Previous title", previous and Titles.GetChoiceName(previous)
        or format("none (saved: %s)", tostring(ns.charDb.previousTitle)))
    local own = Titles.HasOwnFavorites()
    Line("Favorites", format("%d (%s)", Count(own and ns.charDb.favoriteTitles or ns.db.favoriteTitles),
        own and "this character's own" or "shared"))
    Line("Hidden titles", format("%d (the lists show: %s)", Count(ns.db.hiddenTitles), Titles.GetHiddenMode()))
    Line("Hidden expansions", Names(ns.db.hiddenExpansions, Titles.GetExpansionName))
    Line("Hidden activities", Names(ns.db.hiddenActivities, Titles.GetActivityName))
    Line("Sort", Titles.GetSort())
    Line("Debug messages", YesNo(ns.db.debug))
    if ns.Client.hasOutfits then
        PrintOutfitStatus()
    end
end

-- /marquee untagged ----------------------------------------------------------------------------

-- The character's titles under Other: those the data has no activity for, and those newer than
-- the data. The names are in the game's language; the generator's OVERRIDES want the English ones.
local function PrintUntagged()
    local untagged = {}
    for _, titleID in ipairs(Titles.GetKnownTitleIDs()) do
        local tags = ns.TitleData.titles[titleID]
        if not tags or tags[2] == "other" then
            untagged[#untagged + 1] = titleID
        end
    end
    ns:Print(format("%d of your titles are under Other (title data %s):", #untagged, ns.TitleData.build))
    for _, titleID in ipairs(untagged) do
        print(format("  %d  %s%s", titleID, Titles.GetChoiceName(titleID),
            ns.TitleData.titles[titleID] and "" or "  |cffff8000(not in the data)|r"))
    end
end

-- /marquee test --------------------------------------------------------------------------------

-- Acts as if the game put on an outfit by itself (see SituationTitles): the given one, or the
-- first with a title.
local function TestSituation(arg)
    if not ns.Client.hasOutfits then
        ns:Print("This game has no transmog outfits.")
        return
    end
    local outfitID = tonumber(arg)
    if not outfitID then
        for _, info in ipairs(C_TransmogOutfitInfo.GetOutfitsInfo() or {}) do
            if not ns.Client.IsSecret(info.outfitID) and ns.Outfits.GetChoice(info.outfitID) ~= Titles.KEEP then
                outfitID = info.outfitID
                break
            end
        end
    end
    if not outfitID then
        ns:Print("Give an outfit a title first (in the transmog window), or name one: /marquee test situation <outfitID>.")
        return
    end
    ns:Print(format("As if the game put on %s (%d), with the title %s (setting: %s).", GetOutfitName(outfitID),
        outfitID, Titles.GetChoiceName(ns.Outfits.GetChoice(outfitID)), ns.db.situationTitles))
    ns.SituationTitles.OnOutfitPutOn(outfitID)
    local pendingID, choice = ns.SituationTitles.GetPending()
    if pendingID then
        ns:Print(format("Waiting to wear %s: press a key or click the game world, or answer the prompt.",
            Titles.GetChoiceName(choice)))
    else
        ns:Print("Nothing waits: the setting is off, the outfit has no title, or you wear its title already.")
    end
end

-- The average time fn takes, in milliseconds.
local function Time(runs, fn)
    local start = debugprofilestop()
    for _ = 1, runs do
        fn()
    end
    return (debugprofilestop() - start) / runs
end

local function FormatTime(ms)
    return format("%.3f ms", ms)
end

-- Times sorting, searching and the group headers with the character's titles, the Titles list's
-- redraw while it's open, and shows Marquee's memory.
local function TestPerf()
    local titles = GetKnownTitles()
    -- No debug messages while timing (each redraw writes one).
    local debug = ns.db.debug
    ns.db.debug = false
    ns:Print(format("Timing with your %d titles (average of %d runs):", #titles, PERF_RUNS))
    Line("Sort", FormatTime(Time(PERF_RUNS, function()
        Titles.Sort(titles)
    end)))
    for _, search in ipairs({ "", "legion", "xyz" }) do
        Line(format('Search "%s"', search), FormatTime(Time(PERF_RUNS, function()
            ns.TitleList.SplitFavorites(titles, search)
        end)))
    end
    Line("Group headers", FormatTime(Time(PERF_RUNS, function()
        ns.TitleList.GetGroupHeaders(titles)
    end)))
    if ns.Client.HasTitleList() and PaperDollFrame.TitleManagerPane:IsVisible() then
        Line(format("Lists redrawn (%d runs)", PERF_REDRAWS), FormatTime(Time(PERF_REDRAWS, ns.TitleList.RefreshAll)))
    else
        Line("Lists redrawn", "open the Titles list to time it")
    end
    ns.db.debug = debug

    UpdateAddOnMemoryUsage()
    local before = GetAddOnMemoryUsage(addonName)
    collectgarbage("collect")
    UpdateAddOnMemoryUsage()
    Line("Memory", format("%.0f KB (%.0f KB after collecting garbage)", before, GetAddOnMemoryUsage(addonName)))
end

-- Wipes Marquee's saved settings (the account's and this character's) and reloads the interface,
-- after asking first.
local function TestReset(arg)
    if arg ~= "confirm" then
        ns:Print("This wipes Marquee's settings for the account and this character, then reloads the interface. To do it: /marquee test reset confirm")
        return
    end
    wipe(MarqueeDB)
    wipe(MarqueeCharDB)
    ReloadUI()
end

-- A Lua error, to see that an error catcher (e.g. BugSack) shows Marquee's.
local function TestError()
    error("Marquee test error (/marquee test error)")
end

local TESTS = {
    situation = TestSituation,
    perf = TestPerf,
    reset = TestReset,
    error = TestError,
}

function Test.PrintHelp()
    print("Developer commands (development copies only):")
    print("  /marquee status - versions, client, this character's titles and settings")
    print("  /marquee untagged - your titles under Other, for the generator's OVERRIDES")
    print("  /marquee test situation [outfitID] - as if the game put on an outfit by itself")
    print("  /marquee test perf - time sorting, searching and redrawing, and show memory")
    print("  /marquee test reset - wipe Marquee's settings and reload")
    print("  /marquee test error - throw a Lua error")
end

-- Runs a developer command (cmd as typed after /marquee, lowercase). Returns true if it was one.
function Test.HandleCommand(cmd)
    local command, arg = cmd:match("^(%S+)%s*(.-)$")
    if command == "status" then
        PrintStatus()
    elseif command == "untagged" then
        PrintUntagged()
    elseif command == "test" then
        local test, testArg = arg:match("^(%S*)%s*(.-)$")
        local run = TESTS[test]
        if run then
            run(testArg)
        else
            Test.PrintHelp()
        end
    else
        return false
    end
    return true
end
