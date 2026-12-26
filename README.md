# WhatsTheProfit

Kacttus Software's crafting investment analyzer for World of Warcraft: Forever.

Compare crafting costs, estimated profit and ROI for learned and unlearned
recipes using Auctionator prices. Use the
[calculation guide](docs/calculations.md) for a worked example.

## Installation

Install Auctionator for Forever. Extract the player ZIP into
`_forever_/Interface/AddOns/` and check that the resulting path ends in
`WhatsTheProfit/WhatsTheProfit.toc`. Enable both addons before logging in.

## Using WhatsTheProfit

Enable Auctionator and open each of your professions once. Left-click the
minimap hammer or type `/wtp` to toggle the window. Right-click for settings
or drag to reposition. Use `/wtp settings` and **Show minimap button** to
restore a hidden button. The **WhatsTheProfit** button on the Auction House
window uses the same left and right clicks, even if you hide the minimap
button. Neither shortcut starts a scan.

Click a column to sort and select a row for the batch
simulator. Filter by profession or enter a budget in gold. The coin button
copies your current balance. Clear Profitable only to see losses. Enable
Show incomplete for missing quotes.

**Budget** covers one craft plus one purchase of each missing reusable
tool with a verified auction price. Tools already counted in bags or the
bank require no new investment. Hover over the requirements in details to
review the batch capital. Unknown tool costs block a budget match, even
when the operating profit is known. Check station access and whether you
need to retrieve a banked tool before crafting.

If you change professions, open the new profession to scan its recipes.
WTP hides abandoned professions after two matching ownership checks.

**Run a Full Scan in Auctionator before each profit analysis.** Wait for it
to finish at the Auction House. The footer records the last completion WTP
observed for this realm and faction in local time. It shows **unknown** until
the first confirmed completion and **unavailable** if tracking is unsupported.
Hover over the timestamp or **Refresh** for guidance. Refresh only reloads
stored prices. Individual prices can still be old or missing after a scan.

Use the **Learned** menu next to the profession filter to select **Unlearned**
or **All**. Reopen each profession once after upgrading an older catalog.
Rows marked **[U]** show what a craft could earn after learning the recipe.
Profit, ROI and budget exclude the cost of learning it. The addon does not
verify whether a recipe can be bought or learned by this character.
Show incomplete reveals missing prices. Hover over the summary for recipes
excluded because of missing schematics, alternative reagents or bound outputs.

**Recipe price** appears in the details panel when the teaching item matches
the selected recipe and Auctionator has a usable quote. Hover for the item
name and ID. The price is for reference only, independent of batch size,
profit, ROI and filters. A missing line does not mean the recipe is free.
The [teaching item index](docs/architecture.md#teaching-item-index) ships
with WTP. No additional addon is required for the mapping.

- `/wtp elixir` or `/wtp 9187` opens a filtered search.
- `/wtp settings` changes the fee, price age threshold and preferences.
- `/wtp reset` restores the window position. Reset in the window clears filters.
- `/wtp help` and `/wtp credits` open additional information.
- Assign Toggle WhatsTheProfit under AddOns in Keybindings if desired.

Estimates assume all output sells at the displayed price. Check quantities,
requirements, variants, cooldowns and market depth before acting. Tool
purchases are excluded from operating profit. Unverified tools block a
budget match. The fee and rounding rules are provisional.

Run `lua tests/run.lua` from the repository root with Lua 5.1, or use
`python tools/test.py` with Lupa. See [contributing](CONTRIBUTING.md),
[architecture](docs/architecture.md) and [test instructions](docs/testing.md).

The separate [diagnostic addon](diagnostics/WhatsTheProfit) is for local
Forever checks only. It shares the install folder name with the product.
Use a single package at a time. The preview builder combines the runtime
and diagnostic commands into a test-only package.

## License

WhatsTheProfit is licensed under [GPL-3.0-only](LICENSE). The teaching item
index preserves the MIT notice from What's Training? by Sveng. See the
[distribution notice](WhatsTheProfit/LICENSE.txt).

## Project scope

Use recipes reported for the current character's professions and Auctionator
prices in AH Only mode. Default to learned recipes and allow comparisons with
unlearned recipes. Show itemized inputs, yield, configurable commission, estimated net
profit, ROI, margin, break-even, price warnings and quantity simulations.
Provide an independent searchable, sortable window with profession and profit
filters. Include a simple budget filter for one craft, counting required new
tool purchases once. A blank budget disables the filter. Unknown capital
requirements cannot qualify as affordable. No automatic buying or crafting.
Validate Salt Shaker as a separate item transformation before recommending it.
Market depth and capital optimization require further evidence.
