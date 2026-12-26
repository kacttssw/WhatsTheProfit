# WhatsTheProfit changelog

## 0.8.1

- Open WhatsTheProfit from the Auction House or a movable minimap button.
  Right-click either shortcut for settings. Both tooltips show scan status.
- Add the hammer and coins logo to window titles and the addon list.

- Hide abandoned professions after repeated roster checks. Clear a retired
  profession filter and accept a fresh scan after relearning.
- Include each identified missing tool once in capital and budget checks.
  Keep operating profit separate and refresh ownership at the bank.
- Refresh the scan timestamp on completion even without a separate price
  update. Clarify the estimated batch fee in the details panel.
- Show the last recorded Auctionator Full Scan completion in the footer
  and recommend a fresh scan before each profit analysis. Hover over
  Refresh or the scan time for details.
- Show the Auctionator price and quote age for matching recipe items in
  details only. This reference price has no effect on estimates or filters.
- Added Learned, Unlearned and All views for the character's professions.
  Unlearned estimates exclude recipe acquisition costs. Reopen each
  profession once to populate an older catalog.
- Moved Refresh above Credits to keep the window compact.

- The main window now comes forward as a group when opened or clicked.
- Grouped excluded recipes by reason with counts. The profession arrow
  now points down when closed and up while the menu is open.

- Added average material cost per unit, profit per craft and profit per
  unit to recipe details. Batch estimates keep the list on one craft.
- Added budget coin previews, exclusion reasons and native sort arrows
  where available. Preserved the compact window dimensions.

- Added the compact opportunity window, sortable filters, optional keybinding,
  settings, item tooltips and an expandable batch simulator for local testing.
- Added Auctionator price and age queries, update notifications and a
  character catalog that scans open professions in batches.
- Added offline AH Only estimates, reusable tool purchases, batch simulations,
  a single-craft budget filter and configurable fee and price rounding.
- Added regression tests for observed and hypothetical prices, incomplete
  inputs, rounding boundaries and a synthetic calculation benchmark.
