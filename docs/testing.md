# Testing WhatsTheProfit

## Offline checks

From the repository root run `lua tests/run.lua` with Lua 5.1.
The runner loads the production files in TOC order, checks the economy
without game APIs, then loads the diagnostic addon with isolated stubs.
Run `lua tests/bench.lua` for synthetic CPU measurements. The optional
`python tools/test.py --bench` runs both under Lua 5.1 and LuaJIT 2.1
using Lupa. The runner can use a local Lupa installation in `.local-test/`.
For Windows with Python 3.9 the tested setup uses
`python -m pip install --target .local-test lupa==2.9`.

The benchmark repeats a three-input recipe 58 and 791 times per pass,
then filters cached estimates. Treat results below clock resolution as
unmeasured. Timings exclude client APIs, live scans, combat and rendering.
The diagnostic checks below do not validate the production runtime.

## Stabilization checks for Forever 1.60.1 (71619), enUS, Auctionator 360

Pending in-game verification. Record the actual build and locale, UI scale,
Auctionator version, recipe ID, steps and any Lua error. No trades, crafting,
profession changes or deletion of saved settings are required.

**Minimap and logo (pending).** Start the client with the new texture installed.
Check the hammer and coins on the minimap and window titles. Right-click
before opening the board and verify Settings opens alone. Left-click twice
to open and close WTP. Compare the hover timestamp with the footer. Drag
around the rim at two UI scales and verify release does not open the board.
Check position after `/reload`. Disable Show minimap button, save, reload
and restore via `/wtp settings`. Check that clicks and dragging do nothing
in combat and work again afterward. Confirm native minimap controls still work.

**Auction House shortcut (pending).** Open the Auction House with the
minimap button hidden. Check for a single WhatsTheProfit button with the
hammer icon above the window, or beside/below it if space is limited.
Switch between Blizzard and Auctionator tabs, including Full Scan, and
check the close button, tabs and history panel for overlap at two UI scales.
Compare the tooltip with the minimap after a scan. Both should separate
the scan reminder from the click instructions with a blank line. Only the
minimap should mention dragging. Left-click twice to open and close WTP,
then right-click for settings. Neither action should start a scan. Close
and reopen the Auction House twice. The shortcut should disappear with
its parent and return without duplicates.

1. **Catalog and combat.** Use `/reload`, open `/wtp` and click Reset.
   Open each profession with native filters cleared. Confirm the learned
   and unlearned counts. Close one mid-read, reopen it and check that the
   previous book survives. After normal combat, confirm updates resume.
   Check a second character if available. Only during a planned profession
   change, check after about four seconds out of combat that the old entry
   disappears, a selected old profession resets to All professions, and
   reopening the new profession adds its recipes.
2. **Full Scan.** Note the footer time. Click Refresh and search one item
   manually. Neither should advance it. Finish a Full Scan in Auctionator.
   Check the local completion time, then use `/reload` and confirm it stays.
3. **Fee and yield.** Select All, clear Profitable only and leave the budget
   blank. Try `/wtp 7837` (Fire Oil) or another fixed-yield recipe. Compare
   the client schematic and Auctionator unit quotes. At ten crafts expect
   ten times the inputs and output of one craft (20 units for a yield of two).
   The list stays at one craft. With a 5% fee, multiply gross copper by
   0.05 and round up once. Profit equals gross minus fee minus materials.
   Compare any existing successful sale receipt for a stack with its total,
   quantity, returned deposit, cut and payout. Keep the rule provisional
   until confirmed against receipts, especially near rounding boundaries.
4. **Capital.** With a complete quote, enter exactly the one-craft capital
   in gold, then subtract 0.0001g. The recipe should disappear only at the
   lower limit. Restore the exact limit and increase the batch to ten.
   Expect a batch warning if capital exceeds the budget. Check a transmute
   such as `/wtp 17187` with a Philosopher's Stone, including a banked one
   if available. Check another recipe requiring an unowned tradeable tool
   if available. The tool is charged once in capital and never in operating
   profit. An unpriced or unresolved requirement fails an active budget.
   Station requirements such as Alchemy Lab are not purchases. The price
   of the item that teaches the recipe stays informational.
5. **Fallback and startup.** Disable Auctionator and reload. Expect unavailable
   prices without Lua errors. Re-enable it and reload. For a clean client
   check use a separate test installation or a character with no WTP history.
   A fresh character should have an empty catalog until professions are
   opened. Leave the development junction and existing saved data intact.

## Window test build

Build with `python tools/package_ui.py`. Install the folder from the ZIP
instead of the chat preview. Restart the game after TOC or binding changes.
Keep the existing character SavedVariables. Test out of combat first.

1. Open `/wtp` before opening a profession. Check the saved learned count,
   frame placement, text clipping, button labels and coin textures. With
   a new character, check the empty instructions and automatic scan.
2. Reset filters. Check both professions separately, scroll to the last row
   and reverse each sort. Test blank, 0, 1 and 50 gold. Press Enter to
   commit. Compare the coin button with the character balance. A confirmed
   owned Philosopher's Stone may now allow transmutes under a budget.
3. Clear Profitable only. Search 9187 or 11467. Compare the selected
   elixir with the individual Auctionator quotes. Try 1 and 10 crafts.
   Check that Fire Oil yields 20 items from 10 crafts. Try Shift-click on
   both quantity buttons, manual entry, Escape, links and drag-and-drop.
4. Check incomplete rows and item tooltips alongside WhatsThisFor. Set a
   zero fee, save and verify the calculation. Restore the old fee. Compare
   before and after a manual auction search and a local Refresh.
5. Move to both screen edges, expand details, close and reopen. Check
   `/wtp reset`, `/wtp help`, `/wtp credits`, the optional toggle binding,
   settings persistence after reload and behavior with Auctionator disabled.
   Record the UI scale, resolution, client build and any Lua errors.

### Full scan checks for Forever 1.60.1 (71619), Auctionator 360

Pending in-game validation. Record the build, locale, scan mode and UI scale.

1. After `/reload`, open `/wtp`. Expect unknown until WTP first observes a
   successful full scan. Check all three footer lines for clipping. Hover
   over the scan time and Refresh to read the recommendation.
2. Click Refresh and perform a normal single-item search. Neither should
   start a full scan or advance the time. A failed attempt must also leave
   the last completion unchanged.
3. During a planned Auctionator Full Scan, wait for processing to complete.
   Compare the footer with the local completion time. Check both replicate
   and summary modes when available. Repeat with WTP closed, then reopen.
4. Verify persistence after `/reload` on the same realm and faction. Check
   that a different faction or realm has separate history. With Auctionator
   disabled, expect unavailable. No auction transaction is needed.

### Recipe price checks for Forever 1.60.1 (71619), Auctionator 360

Pending in-game validation. Restart the client after the new TOC entry.
Record the actual build, locale and Auctionator version.

1. Open the profession, then choose All, clear Profitable only and enable
   Show incomplete. Try Alchemy recipe 17187 (teaching item 12958, output
   12360) or Leatherworking recipe 9064 (teaching item 7288, output 7280).
2. If Auctionator has a quote for the teaching item, compare the Recipe
   price line, age and tooltip ID with that item. Check for text clipping.
   Switch between one and ten crafts. The recipe price should stay fixed.
3. Select a recipe without a teaching item, such as 11467. Confirm that
   the previous quote disappears. A missing price should not mark the
   craft incomplete. Recheck after Refresh. No purchase or craft is needed.

### Recipe discovery checks for Forever 1.60.1 (71619), Auctionator 360

Pending in-game validation. Record the actual build, locale, Auctionator
version and any Lua errors. No purchase or craft is needed.

1. Reload the UI, open `/wtp` and click Reset. Expect Learned. Open each
   profession with its native filters cleared and wait for the scan to finish.
   Older catalogs should prompt for a new scan in Unlearned or All.
2. Select one profession. Clear Profitable only, enable Show incomplete
   and leave the budget blank. Compare Learned, Unlearned and All with the
   profession window. Check the counts, [U] markers and excluded reasons.
   Missing schematics should not prevent learned recipes from appearing.
3. Choose an unlearned recipe. Compare output, yield, reagent IDs, quantities
   and Auctionator prices with the client. Check profit at one and ten crafts.
   Verify that the list keeps the one-craft result, the details say Unlearned
   and the recipe purchase price is excluded. Check a missing price if available.
4. Try search, sort, budget, profession changes and rapid status changes.
   Inspect both menus, the summary, long names and Refresh above Credits.
   Check Remember filters across `/reload`, then Reset to Learned.
5. If a recipe is learned during normal play, reopen its profession. Verify
   it moves from Unlearned to Learned and appears exactly once in All.

### Refinement checks for Forever 1.60.1 (71542), enUS

- Open WhatsThisFor and WhatsTheProfit in both orders and overlap their
  windows. Reopen WTP and check that its entire window comes forward.
  With WTP behind another dialog, click its exposed title bar, search box
  and recipe rows in separate trials. Check that no background text or
  buttons appear above WTP and that clicks reach only the front window.
  Verify dragging, recipe details, the profession menu and Settings.
- Check the profession arrow points down when closed, up when open,
  then down after selection, a second click or Reset. Hover the summary
  and verify each exclusion reason appears once with its count and
  alphabetized recipe names. Group counts should sum to the footer total.

- Save a 5% fee, enable Remember filters and set a 1g budget. Enable
  Profitable only and Show incomplete, sort ROI descending, then use
  `/reload` and reopen `/wtp`. Verify each setting before changing filters.
- Hover the summary. Compare each excluded name and reason with the
  profession and item tooltip. Reopen professions to refresh older
  catalog entries shown by recipe ID. Check that missing quotes are
  counted separately. Check the fourth material by scrolling.
- Enter 360.1224, press Enter and hover the budget. Expect 360g 12s 24c.
  Try the wallet button while editing. Restore 1g for the batch check.
- With Fire Oil at 68c, Firefin Snapper at 24c and Empty Vial at 10c,
  ten crafts produce 20 units costing 29c each. With 5% fees the batch
  earns 712c, averaging 71.2c per craft and 35.6c per unit. At 200 crafts
  the 11600c cost triggers a budget warning and profit is 14240c.
  The list still shows one craft. Recalculate if quotes change. Check
  readability at both screen edges. No purchases or crafting required.

## Legacy integration preview

Build with `python tools/package_preview.py`. Use dist/WhatsTheProfit-preview.zip
for local testing only. Restart the client after changing the TOC. Enable
Auctionator and WhatsTheProfit. The preview retains the probe commands below.

1. Run `/wtp catalog`. Expect connected if the update hook was registered.
   Manual means quotes can be requested without update notifications.
2. Open your own Alchemy window with filters cleared. Wait for the summary.
   Repeat for Leatherworking. Compare ID counts and learned counts with
   the character's UI. Use `/wtp scan` while the profession is open to retry.
   Normalized entries exclude unsupported schematics. Close the window.
3. Run `/wtp top`, `/wtp top 50` and `/wtp detail 11467`. The top five
   are ordered by operating profit for one craft, including losses if
   necessary. The optional budget uses whole gold, excludes unresolved
   requirements and accepts zero. Old means over two days in this preview.
   Compare material prices and output with `/wtp prices`. Missing prices
   must not generate profit. These are estimates using 5% rounded up.
   Supply, demand, variants, bindings, readiness and tool ownership remain
   unverified. Never use these test rows as trading instructions.
4. Search manually in the AH, wait for results and compare `/wtp catalog`
   update counts. Rerun `/wtp top`. If needed, `/wtp refresh` clears WTP's
   cache only. No WTP command scans the AH or initiates a transaction.
5. Run `/reload`, then `/wtp catalog` before opening a profession. Books
   should remain for this character. The session update count resets.
   Try another character if available. Close the profession mid-scan to
   verify that the previous book remains. Repeat with Auctionator disabled
   and check for a diagnostic message instead of a Lua error.

## Forever diagnostic checklist

Build the diagnostic ZIP with `python tools/package_probe.py`. It contains
only the probe TOC, Core.lua and Probe.lua. See the
[observations](forever-observations.md) for build-specific results.

Use a test character out of combat. Extract the test ZIP under
`_forever_/Interface/AddOns/` with the game closed if it is not installed.
Check for exactly one WhatsTheProfit folder containing WhatsTheProfit.toc.
Enable WhatsTheProfit and Auctionator. The login message gives the command
alias. If another addon already registered /wtp, try /whatstheprofit.

## First session

1. Run `/wtp status` and `/wtp prices`. Compare build, interface, locale,
   Auctionator version, callback and prices with the client. The seven
   IDs cover Sungrass, Goldthorn, Crystal Vial, Elixir of Greater Agility,
   Deeprock Salt, Refined Deeprock Salt and Salt Shaker. Retry after
   hovering an uncached item. Zero days is a day bucket, not a timestamp.
2. Open your own profession, wait for it to load and run `/wtp recipe`.
   Compare profession ID, name, rank and cap with the UI. The learning
   counts cover only the first 40 IDs. Elixir 11467 is checked separately
   if listed. Try a filter, clear it and repeat. Repeat
   for a second profession if available. In Alchemy use `/wtp recipe 11467`.
   Compare learned status, output 9187, yield and one each of 8838, 3821,
   8925. Record differences. A direct lookup alone cannot prove ownership.
   Optional checks include Mooncloth 18560 and Arcanite 17187.
3. At the AH manually search Sungrass, open the offers and wait. Run
   `/wtp depth 8838` before leaving the results. Compare the first five
   rows with visible quantities and unit or total buyouts. Note whether
   the UI allows selecting a partial stack without confirming a purchase.
   Repeat with Salt Shaker and `/wtp depth 15846` when listed. Item results
   use the last observed item key. A missing event, incomplete page, legacy
   AH or stale cache can give no rows. This does not prove zero supply.
4. Run `/wtp prices`, `/wtp salt` and `/wtp status`. Compare event counters
   before and after searches. If you already planned an Auctionator scan,
   repeat after it finishes. WTP does not request a scan.
5. Log out normally or use `/reload` to flush SavedVariables. The account
   file is `_forever_/WTF/Account/<account>/SavedVariables/WhatsTheProfit.lua`.
   Share only this file or paste diagnostic lines without the account path.
   It retains up to 300 timestamped lines across sessions. Event counters
   reset on reload. Record visible discrepancies separately. Do not send
   an entire WTF directory. Disable the probe after testing if desired.

## Follow-up checks

- Run `/wtp cooldowns` with the character's own profession open. Compare
  with the active recipe timer in the UI. Leave the window open until
  the checked count appears. The scan reads 20 IDs per batch and prints
  up to 15 timer candidates. A positive recipe timer or a spell duration
  over two seconds is a candidate, not proof of an active cooldown.
  For Leatherworking, output15409 counts matching output IDs across all
  returned recipes, including unlearned recipes. Unresolved outputs
  prevent a definitive absence claim. Recipe values are the first three raw
  returns. Spell and bag slot values show start/duration/enabled. A spell
  lookup by recipe ID is experimental. Missing values do not imply readiness.
- Run `/wtp salt` with the bank open if available. Compare default count,
  bank-inclusive count and matching bag slots. Check where the tool is
  stored before interpreting a zero. No need to move it or use it.

- Repeat with Auctionator disabled. Expect no Lua errors and unavailable
  quotes. Re-enable it afterwards. Check coexistence with WhatsThisFor.
- If you already own a Salt Shaker, record the tooltip requirements, bag
  count and remaining cooldown. Only during a normal planned use, compare
  counts of 8150 and 15409 and run `/wtp salt` before and after. A zero
  duration or no tool is inconclusive. Compare a full observed duration to
  the unverified 255600-second hypothesis. Check shared timers separately.
- Check existing successful AH receipts for sale total, quantity, returned
  deposit, cut, net payout and AH type. Compare different totals near fee
  rounding boundaries and stack sizes. Check allowed price increments in
  the listing UI without submitting. Never infer a sale from a missing
  listing. No transaction is required for this checklist.

All prices are copper. `nil` means no value returned, `unavailable` means
the function was absent, and `error` means the call failed. None means
free materials. The probe does not read mail or persist seller identities.
