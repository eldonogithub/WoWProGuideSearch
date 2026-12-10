# WoW-Pro Guide Search

A standalone companion addon for WoW-Pro's **Current Guide** window on WoW Forever.

Search quest titles, instruction text, or quest IDs. Matching ignores letter case and
WoW color/texture formatting; multiple words must all match. Results preserve original
step numbers and checkbox actions. A counter shows matching versus eligible steps.
The search respects WoW-Pro's class, race, and quest-visibility filters.

Click **Filter** to switch to **Find**: the full guide remains visible, the selected
match is highlighted, and Previous/Next scroll between matches (wrapping at either end).
Find starts at the first match at or after the current tracker step, if one exists.
The result shows the original step number, current tracker step, and Completed,
Skipped, Upcoming, Earlier in guide, or Current status. Earlier does not imply completed.
Scroll freely to read the surrounding steps without changing your search.
In Find mode, Enter finds the next match and Shift+Enter finds the previous one.

Use **X** or Escape to clear. In Filter mode, Enter releases keyboard focus. Changing guides clears the
search. Filtering only changes the Current Guide display; it does not complete, skip,
or reorder guide steps. The normal tracker continues to work independently.

## Installation

Copy `WoWProGuideSearch` into `Interface/AddOns` beside `WoWPro`, then reload the UI.
Open WoW-Pro's Current Guide window. Requires the Current Guide API present in the
installed December 2026 WoW-Pro build. This addon adapts that panel's renderer while a
search is active; future WoW-Pro changes may require an update.

## Development

`Search.lua` is independent of the UI and can be exercised with Lua 5.1. All addon code
is MIT licensed. WoW-Pro is a separate dependency and is not bundled.
