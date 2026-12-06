# Testing Marquee

How to try Marquee in the game, and what to check before a release. This file and the `Debug`
folder are left out of release zips (see `.pkgmeta`).

## Setup

- **A development copy**: link the repository into the game's AddOns folder, e.g.
  `ln -s ~/Sites/addons/Marquee "/Applications/World of Warcraft/_retail_/Interface/AddOns/Marquee"`.
  A linked copy loads `Debug\Test.lua` (its TOC line is between `#@debug@` markers, which only the
  release packager takes out), so the developer commands below work.
- **WoW settings**:
  - `/console scriptErrors 1` shows Lua errors in a window (or use an error catcher like BugSack).
  - `/console taintLog 1` writes taint to `Logs/taint.log` (in the game's `_retail_` folder), when
    Blizzard's frames break after Marquee touched them (e.g. "Interface action failed because of
    an AddOn"). Set it back to 0 afterwards; the log grows quickly.
  - `/reload` after changing a Lua file; a changed TOC or a new file needs a restart of the game.
- `/marquee debug` turns debug messages on or off: list redraws, key bindings, Enter in the
  search box, outfit titles, with the time (`GetTime()`) in each line.

## Developer commands

Only in a development copy (see `Debug/Test.lua`); their messages aren't translated.

| Command                              | What it does                                                        |
|--------------------------------------|---------------------------------------------------------------------|
| `/marquee status`                    | Versions (Marquee, game, title data), what the client can do, this character's titles and settings, the outfit worn and a title waiting |
| `/marquee untagged`                  | This character's titles under Other, with their IDs, to add to the generator's `OVERRIDES` |
| `/marquee test situation [outfitID]` | As if the game put on an outfit by itself (the first with a title, or the one given) |
| `/marquee test perf`                 | Times sorting, searching, group headers and a redraw of the open lists; shows Marquee's memory |
| `/marquee test reset`                | Wipes Marquee's settings (account and this character) and reloads, after asking |
| `/marquee test error`                | Throws a Lua error, to see it in the error window or BugSack         |

`/dump Marquee.Titles.GetTags(813)` or `/tinspect Marquee` look inside the addon (the global
`Marquee` is only there in a development copy).

## After a patch

1. Update `## Interface:` in `Marquee.toc` (Retail: `12.1.7` is `120107`; WoW Forever: `1.60.1` is
   `16001`). The installed versions are in `/Applications/World of Warcraft/.build.info`.
2. `python3 tools/generate_title_data.py --check` says whether the patch added or changed titles.
   If so, run it without `--check`, tag the new titles it lists as untagged in `OVERRIDES`, and
   run it again.
3. In the game, `/marquee status` should show the title data's build as the game's.

## Checklist

Tick what a change touches; before a release, go through all of it in Retail, and the Titles list
part in WoW Forever.

### Titles list (Character window, Titles tab)

- [ ] Search finds titles by name, expansion ("legion") and activity ("pvp"); the empty box says
      how many titles there are.
- [ ] Enter in the search box wears the highlighted title; a stray Enter does nothing.
- [ ] The search is empty again after closing and opening the Character window.
- [ ] Filter: expansions and activities with their counts, Check All / Uncheck All, Hidden titles
      (hide, only, all), and the reset button.
- [ ] While filters hide titles: the empty search box says "Search 42 of 142 titles", and the last
      row "Reset filters" resets them (the text fits the row); while searching, the row only
      shows when the filters hide titles that match. Titles hidden by hand don't count. Also in
      the outfit picker.
- [ ] Gear menu: Sort by name, expansion and activity. Sorted by expansion or activity, each group
      has a header with its count; groups emptied by the search or a filter lose their header.
- [ ] Hovering and clicking cards, also right below a header and above a divider: only the card
      lights up and reacts.
- [ ] The star makes a title a favorite (it moves to the top); Own favorites for this character
      switches between the character's and the shared list.
- [ ] Right-click: Favorite, Hide / Unhide, Use for outfit (Retail).
- [ ] No Title, Random and Random Favorite (only with a favorite) work.
- [ ] Previous title: after changing your title (from the list, Random, an outfit), the row below
      Random shows the title you wore before, with "Previous title" in its tooltip. Clicking it
      wears that title and says so; clicking again swaps back. No row before the first change.
- [ ] Long titles get a smaller font, or end in "..." with the whole title in the tooltip.

### Key bindings and commands

- [ ] Options > Keybindings has a Marquee section: open titles, random title, random favorite.
- [ ] Each binding works, and the random and previous ones say which title you now wear.
- [ ] `/marquee`, `/marquee random`, `/marquee random favorite`, `/marquee previous` and
      `/marquee help` (lists the commands, and the developer ones in a development copy).
- [ ] The addon compartment entry opens the Titles list.

### Outfit titles (Retail)

- [ ] Transmog window: the Title selector shows the shown outfit's title; the picker has the
      Filter button, search, Enter, headers and favorites; choosing closes it.
- [ ] Choosing a title for the outfit you're wearing wears it right away.
- [ ] Putting an outfit on wears its title: from the transmog window (its icon, and Save), and
      from an action bar: Blizzard's (click and key, with "Cast on key down" on and off), Dominos,
      Bartender, ElvUI.
- [ ] An outfit on cooldown doesn't change the title.
- [ ] The outfit's tooltip (transmog window and action bar) says "Title: ...".
- [ ] With the Titles list and the transmog window both open, a change in one (favorite, filter,
      order, Use for outfit) shows in the other.

### Situation titles (Retail)

Use `/marquee test situation` instead of changing your spec or zone.

- [ ] On your next key or click: the next key press, a click on the game world or an action
      button wears the title, and says which.
- [ ] Ask: the prompt's Wear wears it and says which; Not now and Escape drop it.
- [ ] Don't change the title: nothing waits.
- [ ] In combat nothing happens; the title waits until the fight is over.

### Options

- [ ] Retail: Options > AddOns > Marquee has the outfit setting; the gear menu's Open Options opens
      it, and is greyed out in combat.
- [ ] WoW Forever: no Marquee page, and no Open Options in the gear menu.

### Languages

- [ ] Switch the game's language (or check a translation file) after adding text: every string in
      the code is in all nine `Locales` files.

## Release

1. Update `CHANGELOG.md` and `## Version:` in `Marquee.toc` (the release workflow checks it matches
   the tag).
2. Go through the checklist.
3. Commit, tag the version (e.g. `0.5.0`) and push the commit and the tag; the workflow builds the
   zip and CurseForge packages it.
