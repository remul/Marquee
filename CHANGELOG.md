# Changelog

## 0.6.0

- **Previous title**: go back to the title you wore before, from the row below Random in the
  Titles list, a key binding or `/marquee previous`. Use it again to swap back: handy after a
  random title you didn't like.
- **See when filters hide titles**: the search box says "Search 42 of 142 titles", and the end of
  the list has **Reset filters**. While you search, it shows when the filters hide titles that
  match.

## 0.5.0

- **Key bindings** to open your titles, wear a random title and wear a random favorite title, in
  the Marquee section of Options > Keybindings.
- **Group headers**: sorted by expansion or activity, each group of titles has a header with how
  many titles it has.
- **The titles of patches 12.1.5 and 12.1.7** have their expansion and activity, e.g. the Delve
  titles of Kindo'jan's Labyrinth and the Talebound titles. Titles from later patches count as the
  newest expansion until Marquee knows them.
- The Titles list and the outfit title picker show each other's changes (favorites, hidden titles,
  filters, order) while both are open.
- The Titles list's search starts empty each time you open it.
- "Wear" in the outfit title prompt says which title you now wear.
- Debug messages are switched with `/marquee debug` only; the Options page has the outfit settings.
- The search is quicker.

## 0.4.1

- Updated for patch 12.1.7.

## 0.4.0

- **WoW Forever**: Marquee runs there too. The Filter menu offers only the expansions and
  activities the game has; outfit titles stay in Retail, where its transmog outfits are.
- The search is quicker: typing no longer sorts all your titles again.

## 0.3.1

- Updated for patch 12.1.5.

## 0.3.0

- **Sort** the titles by name, expansion or activity, in the gear menu next to the search box.
  The outfit title picker uses the same order.
- **Search finds expansions and activities too**: "legion" shows Legion's titles, "pvp" the PvP
  ones. The empty search box says how many titles the list has.
- **Enter in the search box** wears the first title found (in the outfit title picker: chooses
  it). Favorites and titles found by name come first; the card Enter would pick is highlighted.
- **Right-click a title** for Favorite, Hide, and **Use for outfit** to give it to one of your
  outfits straight from the Titles list.
- **Hide titles** you never want to see. Hidden titles are left out of the lists and of Random;
  the Filter menu's **Hidden titles** shows them again (only them, or all titles).
- **The Filter menu shows how many titles** each expansion and activity has.
- **Outfit titles from Bartender, Dominos and ElvUI** action bars, by click and by key.
- **New languages**: Spanish, Portuguese, Simplified and Traditional Chinese, and Korean.
- Fixed: Random Favorite showed when all favorites were hidden, and then had none to pick.

## 0.2.2

- **Outfit titles for outfits the game puts on by itself** are now worn with your next key press,
  or click on the game world or an action button, instead of asking first. Asking is still in
  Options (**When the game changes your outfit**). Characters that already have a setting keep it.
- **Simpler README**, written for players.

## 0.2.1

- **Long titles fit better** in the Titles list and the outfit title picker: titles too long for a
  card get a slightly smaller font, and take the star's space while the star doesn't show. While it
  shows, a long title ends in "..." instead of changing size.

## 0.2.0

- **Outfit titles for outfits the game puts on by itself** (situations): Marquee asks whether to
  wear the outfit's title. In Options (**When the game changes your outfit**) your next key press,
  or click on the game world or an action button, can wear it instead, or the title stays as it
  is. Never in combat: the title waits until the fight ends.
- **The gear** next to the search box is grey, and gold while you point at it or its menu is open.

## 0.1.2

- **37 more titles sorted** into the filter's activities (PvP, quests, reputation, Delves, pet
  battles, world events, Skyriding, exploration and expansion features); fewer titles are left
  under Other.

## 0.1.1

- **Outfit titles follow Save Outfit**: saving changes to an outfit puts it on, so its title is
  worn too.
- **Choosing a title for the outfit you're wearing** wears it right away, instead of the next time
  you put the outfit on.

## 0.1.0

- First version.
- **Search and filters** above the Titles list (the Filter button, then the search box below it) in the Character window: search your titles by
  name, and filter them by **expansion** and by **activity** (raids, dungeons, Delves, PvP, world
  events, reputation, quests, professions, and more). Filters are saved; the Filter button's reset
  shows them all again.
- **Title cards**: the titles in the list are rounded cards like Lineup's, with a bit of space
  between them. The chosen title has a gold outline instead of a check mark, so titles have the
  whole width. Lines divide No Title and the Random rows, your favourites, and your other titles.
- **Favourites**: click the star on a title (it shows while you point at the title) to make it a
  favourite. Favourites come right after "No Title", before your other titles.
- **Gear menu** next to the search box: **Own favorites for this character** lets a character keep
  its own favorite titles instead of the shared ones (each character starts with the shared ones).
  **Open Options** at the bottom opens Marquee's settings for all characters in Blizzard's
  Options (AddOns tab).
- **Random titles**: **Random** and **Random Favorite** below "No Title" wear a random title (or
  favorite) when clicked; `/marquee random` and `/marquee random favorite` do the same, e.g. from a
  macro.
- **A title for each outfit**: in the transmog window, **Title** at the top right of the character
  preview shows the outfit's title; click it to choose one (or No Title, Random, Random Favorite)
  from a list with the same filters, search and favourites as the Titles list. Putting the outfit on wears it: clicking its icon
  in the transmog window, or using the outfit on Blizzard's action bars (click or key). The
  outfit's tooltip shows its title. Outfits the game switches to by itself don't change the title
  (the game only allows that from a click or key press).
- `/marquee` opens the Character window on the Titles list.
