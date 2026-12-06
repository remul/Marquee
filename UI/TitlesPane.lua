local _, ns = ...
local Titles = ns.Titles
local TitleList = ns.TitleList

-- A search box and a Filter menu above the Titles list in the Character window, the list's rows
-- drawn as cards like Lineup's, Random rows, and favourite titles at the top. Blizzard's list keeps
-- working as before: Marquee only changes which of its titles show, in which order, and how its
-- rows look.
local TitlesPane = {}
ns.TitlesPane = TitlesPane

-- Height of the rows above the list (filter; search and options; space); the list moves down
-- by this much.
local HEADER_HEIGHT = 68
local pane, searchBox, filterDropdown
-- The title Enter in the search box wears (see TitleList.GetEnterChoice).
local enterChoice

-- Blizzard's titles without "No Title", sorted: kept while its list and the order stay the same, so
-- typing a search doesn't sort them all again.
local sorted = { titles = {} }

local function GetSortedTitles()
    local source, sort = pane.titles or {}, Titles.GetSort()
    if sorted.source ~= source or sorted.sort ~= sort or sorted.count ~= #source then
        local titles = {}
        for _, playerTitle in ipairs(source) do
            if playerTitle.id ~= Titles.NO_TITLE then
                titles[#titles + 1] = playerTitle
            end
        end
        Titles.Sort(titles)
        sorted.source, sorted.sort, sorted.count, sorted.titles = source, sort, #source, titles
    end
    return sorted.titles
end

-- Shows "No Title", the Random rows, the favourite titles, then the others (each in the chosen
-- order, see Titles.Sort), leaving out the titles that don't pass the search and filters, and
-- Reset filters while the filters hide some.
-- Blizzard's list of titles isn't changed: "No Title" is a copy with its mark, and the Random rows'
-- IDs (below Blizzard's -1) never reach the game (see OnCardClick).
local function FilterList()
    local titles = GetSortedTitles()
    local search = TitleList.GetSearch(searchBox)
    local favorites, others, filtered = TitleList.SplitFavorites(titles, search)
    ns:Debug(format('Titles list: %d favorites and %d other titles of %d shown, %d hidden by filters'
        .. ' (search "%s", sort %s)', #favorites, #others, #titles, filtered, search, Titles.GetSort()))
    enterChoice = TitleList.GetEnterChoice(searchBox, favorites, others)
    TitleList.UpdateSearchCount(searchBox, #favorites + #others, filtered)
    local choices = TitleList.GetRandomRows(titles)
    tinsert(choices, 1, TitleList.CreateChoiceRow(Titles.NO_TITLE))
    for _, row in ipairs(TitleList.GetPreviousRows()) do
        choices[#choices + 1] = row
    end
    local dataProvider = TitleList.CreateDataProvider({ choices, favorites, others,
        TitleList.GetResetRows(filtered) }, TitleList.GetGroupHeaders(others))
    pane.ScrollBox:SetDataProvider(dataProvider, ScrollBoxConstants.RetainScrollPosition)
end

-- Redraws the list after the search, a filter or a favourite changed.
-- Only while the list can be seen: the pane stays shown itself while the Character window is
-- closed, and Blizzard fills the list again when it opens.
local function Refresh()
    if pane:IsVisible() then
        FilterList()
    end
end

-- The card's outline (gold for the chosen title, light while hovered or picked by Enter in the
-- search box) and its star: always on favourites, and on the others while the card is hovered, to
-- make them one. "No Title" has none.
local function UpdateCard(button)
    local hovered = TitleList.IsMouseOverCard(button)
    ns.UpdateCardOutline(button.MarqueeOutline, pane.selected == button.titleId,
        hovered or button.titleId == enterChoice)
    local favorite = Titles.IsFavorite(button.titleId)
    local star = button.MarqueeStar
    -- Only real titles have a star: not "No Title" or the Random rows.
    star:SetShown(button.titleId > 0 and (favorite or hovered))
    star.Icon:SetAtlas(favorite and "auctionhouse-icon-favorite" or "auctionhouse-icon-favorite-off")
    TitleList.FitText(button.text, button.MarqueeFill, star:IsShown())
end

local function CreateStar(button)
    local star = CreateFrame("Button", nil, button)
    star:SetSize(14, 14)
    star.Icon = star:CreateTexture(nil, "ARTWORK")
    -- Smaller than the button, so the star is easy to click.
    star.Icon:SetSize(11, 11)
    star.Icon:SetPoint("CENTER")
    star:SetScript("OnClick", function()
        local favorite = not Titles.IsFavorite(button.titleId)
        Titles.SetFavorite(button.titleId, favorite)
        PlaySound(favorite and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        TitleList.RefreshAll()
    end)
    star:SetScript("OnEnter", function()
        GameTooltip:SetOwner(star, "ANCHOR_RIGHT")
        GameTooltip:SetText(Titles.IsFavorite(button.titleId) and BATTLE_PET_UNFAVORITE or BATTLE_PET_FAVORITE)
        GameTooltip:Show()
        UpdateCard(button)
    end)
    star:SetScript("OnLeave", function()
        GameTooltip_Hide()
        UpdateCard(button)
    end)
    return star
end

-- The character's outfits ({ outfitID, name } each, in the transmog window's order), or none if
-- the game doesn't give them.
local function GetOutfits()
    local outfits = {}
    if not ns.Client.hasOutfits then
        return outfits
    end
    for _, info in ipairs(C_TransmogOutfitInfo.GetOutfitsInfo() or {}) do
        if not ns.Client.IsSecret(info.outfitID) and not ns.Client.IsSecret(info.name) then
            outfits[#outfits + 1] = info
        end
    end
    return outfits
end

-- A title's right-click menu: Favorite, Hide, and the outfits to wear it with (checked for those
-- that do; unchecking leaves the outfit without a title).
local function ShowTitleMenu(button)
    local titleID = button.titleId
    MenuUtil.CreateContextMenu(button, function(_, root)
        root:CreateTitle(Titles.GetChoiceName(titleID))
        local favorite = Titles.IsFavorite(titleID)
        root:CreateButton(favorite and BATTLE_PET_UNFAVORITE or BATTLE_PET_FAVORITE, function()
            Titles.SetFavorite(titleID, not favorite)
            TitleList.RefreshAll()
        end)
        local hidden = Titles.IsHidden(titleID)
        root:CreateButton(hidden and ns.L["Unhide"] or ns.L["Hide"], function()
            Titles.SetHidden(titleID, not hidden)
            TitleList.RefreshAll()
        end)

        local outfits = GetOutfits()
        if #outfits > 0 then
            local outfitMenu = root:CreateButton(ns.L["Use for outfit"])
            for _, outfit in ipairs(outfits) do
                outfitMenu:CreateCheckbox(outfit.name, function()
                    return ns.Outfits.GetChoice(outfit.outfitID) == titleID
                end, function()
                    local used = ns.Outfits.GetChoice(outfit.outfitID) == titleID
                    ns.Outfits.SetChoice(outfit.outfitID, used and Titles.KEEP or titleID)
                    ns.Outfits.OnChoiceChanged(outfit.outfitID)
                    TitleList.RefreshAll()
                end)
            end
        end
    end)
end

-- Turns one of Blizzard's title rows into a card, the first time it's shown: the text takes the
-- width the check mark had, a star marks favourites, and the outline shows the chosen title.
-- A Random row wears a random title, Previous the title worn before, Reset filters resets them;
-- the others do what Blizzard's do (wear their title). A right click on a title opens its menu
-- (see ShowTitleMenu).
local function OnCardClick(button, mouseButton)
    if mouseButton == "RightButton" then
        if button.titleId > 0 then
            ShowTitleMenu(button)
        end
    elseif button.titleId == Titles.RANDOM or button.titleId == Titles.RANDOM_FAVORITE then
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        ns.WearRandomTitle(button.titleId == Titles.RANDOM_FAVORITE)
    elseif button.titleId == Titles.RESET_FILTERS then
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        TitleList.ResetFilters()
    elseif button.titleId == Titles.PREVIOUS then
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        ns.WearPreviousTitle()
    else
        PlayerTitleButton_OnClick(button)
    end
end

local function CreateCard(button)
    button.MarqueeFill = ns.CreateCardFill(button)
    button.MarqueeOutline = ns.CreateCardOutline(button)
    button.MarqueeStar = CreateStar(button)
    button.MarqueeStar:SetPoint("RIGHT", button.MarqueeFill, "RIGHT", -6, 0)
    button:GetHighlightTexture():SetAlpha(0)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnClick", OnCardClick)
    -- The right side is set by TitleList.FitText.
    button.text:ClearAllPoints()
    button.text:SetPoint("LEFT", button.MarqueeFill, "LEFT", 10, 0)
    -- One line for every title (Blizzard's wrap to two lines when they fit): long ones get a smaller
    -- font, and if that isn't enough end in "...", with the whole title in their tooltip.
    button.text:SetWordWrap(false)
    button:HookScript("OnSizeChanged", function()
        TitleList.FitFont(button.text, button.MarqueeFill)
    end)
    button:HookScript("OnEnter", function()
        UpdateCard(button)
        if button.titleId == Titles.PREVIOUS then
            -- Its name is the previous title's; the tooltip says what the row is.
            GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
            GameTooltip_SetTitle(GameTooltip, ns.L["Previous title"])
            GameTooltip_AddNormalLine(GameTooltip, Titles.GetChoiceName(Titles.PREVIOUS))
            GameTooltip:Show()
        else
            TitleList.ShowFullTitle(button, button.text, button.MarqueeFill)
        end
    end)
    button:HookScript("OnLeave", function()
        UpdateCard(button)
        GameTooltip_Hide()
    end)
end

-- Blizzard's look of a row, hidden for the card's.
local BLIZZARD_REGIONS = { "BgTop", "BgMiddle", "BgBottom", "Stripe", "Check", "SelectedBar" }

-- Runs after Blizzard set up a row (its title, check mark and stripe): hides Blizzard's look and
-- shows the card's.
local function UpdateButton(button, elementData)
    if not button.MarqueeOutline then
        CreateCard(button)
    end
    TitleList.UpdateDivider(button, elementData.dividerAfter == true)
    TitleList.UpdateHeader(button, elementData.header, button.MarqueeFill, button.MarqueeOutline)
    for _, key in ipairs(BLIZZARD_REGIONS) do
        button[key]:Hide()
    end
    -- Rows are reused, so titles get their gold back.
    TitleList.SetTextColor(button.text, button.titleId)
    TitleList.FitFont(button.text, button.MarqueeFill)
    UpdateCard(button)
end

-- The gear is grey, and gold (as drawn) while hovered or while its menu is open.
local function UpdateOptionsButton(button, hovered)
    local active = button.menuOpen or hovered
    local texture = button:GetNormalTexture()
    texture:SetDesaturated(not active)
    texture:SetVertexColor(active and 1 or 0.8, active and 1 or 0.8, active and 1 or 0.8)
end

-- The gear next to the search box: the order of the titles (for all characters), this character's
-- settings, and a button at the bottom for the account's settings in Blizzard's Options (which
-- can't be opened in combat), where Marquee has them (see Options).
local function ShowOptionsMenu(button)
    MenuUtil.CreateContextMenu(button, function(_, root)
        root:AddMenuAcquiredCallback(function()
            button.menuOpen = true
            UpdateOptionsButton(button, button:IsMouseOver())
        end)
        root:AddMenuReleasedCallback(function()
            button.menuOpen = false
            UpdateOptionsButton(button, button:IsMouseOver())
        end)
        root:CreateTitle(ns.L["Sort by"])
        for _, sort in ipairs({
            { Titles.SORT_NAME, NAME },
            { Titles.SORT_EXPANSION, EXPANSION_FILTER_TEXT },
            { Titles.SORT_ACTIVITY, ns.L["Activity"] },
        }) do
            root:CreateRadio(sort[2], function()
                return Titles.GetSort() == sort[1]
            end, function()
                Titles.SetSort(sort[1])
                TitleList.RefreshAll()
            end)
        end

        root:CreateDivider()
        root:CreateTitle(UnitName("player"))
        local ownFavorites = root:CreateCheckbox(ns.L["Own favorites for this character"], function()
            return Titles.HasOwnFavorites()
        end, function()
            Titles.SetOwnFavorites(not Titles.HasOwnFavorites())
            TitleList.RefreshAll()
        end)
        ownFavorites:SetTooltip(function(tooltip, elementDescription)
            GameTooltip_SetTitle(tooltip, MenuUtil.GetElementText(elementDescription))
            GameTooltip_AddNormalLine(tooltip, ns.L["This character keeps its own favorite titles. Off: it shares the favorites of your other characters. Both lists are kept when you switch."])
        end)

        if not ns.Options:HasCategory() then
            return
        end
        root:CreateDivider()
        local open = root:CreateButton(ns.L["Open Options"], function()
            ns.Options:Open()
        end)
        open:SetEnabled(not InCombatLockdown())
        open:SetTooltip(function(tooltip, elementDescription)
            GameTooltip_SetTitle(tooltip, MenuUtil.GetElementText(elementDescription))
            GameTooltip_AddNormalLine(tooltip, ns.L["Marquee's settings for all your characters, in Blizzard's Options."])
            if InCombatLockdown() then
                GameTooltip_AddErrorLine(tooltip, ERR_NOT_IN_COMBAT)
            end
        end)
    end)
end

local function CreateOptionsButton()
    local button = CreateFrame("Button", nil, pane)
    button:SetSize(18, 18)
    button:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
    button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    button:SetScript("OnClick", ShowOptionsMenu)
    button:SetScript("OnEnter", function()
        UpdateOptionsButton(button, true)
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:SetText(OPTIONS)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        UpdateOptionsButton(button, false)
        GameTooltip_Hide()
    end)
    UpdateOptionsButton(button, false)
    return button
end

-- Above the list: the Filter button, then the search box and the options gear (HEADER_HEIGHT
-- leaves some space below them).
local function CreateHeader()
    filterDropdown = CreateFrame("DropdownButton", nil, pane, "WowStyle1FilterDropdownTemplate")
    filterDropdown:SetHeight(22)
    filterDropdown:SetPoint("TOPLEFT", pane, "TOPLEFT", 4, -6)
    -- As wide as the list with its scroll bar.
    filterDropdown:SetPoint("RIGHT", pane, "RIGHT", 16, 0)
    TitleList.SetupFilterDropdown(filterDropdown, GetSortedTitles)

    local optionsButton = CreateOptionsButton()
    optionsButton:SetPoint("TOPRIGHT", filterDropdown, "BOTTOMRIGHT", 5, -8)

    searchBox = CreateFrame("EditBox", nil, pane, "SearchBoxTemplate")
    -- The search box's frame starts a little left of its field, so it's moved right to line up.
    searchBox:SetPoint("TOPLEFT", filterDropdown, "BOTTOMLEFT", 8, -6)
    searchBox:SetPoint("RIGHT", optionsButton, "LEFT", -2, 0)
    searchBox:SetHeight(22)
    searchBox:SetAutoFocus(false)
    searchBox:HookScript("OnTextChanged", Refresh)
    TitleList.SetupSearchEnter(searchBox, function()
        return enterChoice
    end, function(titleID)
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        SetCurrentTitle(titleID)
    end, Refresh)
end

function TitlesPane:Setup()
    pane = PaperDollFrame.TitleManagerPane
    CreateHeader()

    -- Move the list (and with it the scroll bar) below the rows above it.
    local scrollBox = pane.ScrollBox
    local width, height = scrollBox:GetSize()
    scrollBox:ClearAllPoints()
    scrollBox:SetPoint("TOPLEFT", CharacterFrameInsetRight, "TOPLEFT", 4, -4 - HEADER_HEIGHT)
    scrollBox:SetSize(width, height - HEADER_HEIGHT)

    -- Taller rows with space between them (Blizzard's: 22 high, no space), and dividers.
    TitleList.SetupView(scrollBox:GetView(), 4, 10, 5, 0)

    hooksecurefunc("PaperDollTitlesPane_UpdateScrollBox", FilterList)
    hooksecurefunc("PaperDollTitlesPane_InitButton", UpdateButton)
    TitleList.AddRefresh(Refresh)
    -- The search starts empty each time the list opens, as the outfit picker's does. Blizzard fills
    -- the list again when it shows.
    pane:HookScript("OnHide", function()
        searchBox:ClearFocus()
        searchBox:SetText("")
    end)
end
