# WhatsTheProfit

## Summary

Compare estimated crafting profits with Auctionator prices and see what you could earn from recipes you haven't learned yet.

## Description

**Which recipes are worth crafting, and which ones are worth learning?**
WhatsTheProfit (WTP) helps you compare the recipes in your professions in
World of Warcraft: Forever. **Install Auctionator for price data.**
Type `/wtp` to see material costs, estimated
profit after auction fees, and return on investment (ROI) side by side.

### Find your next craft

Left-click the hammer on your minimap to open or close WTP. Right-click for
settings or drag to reposition it. If you hide the button, type `/wtp settings`
and enable **Show minimap button** to bring it back.

At the Auction House, use the **WhatsTheProfit** button to open the board
after a Full Scan. Right-click it for settings. This shortcut stays available
even if you hide the minimap button.

- Sort by **Profit** to find the biggest estimated gain per craft, or by **ROI** to compare returns relative to material costs.
- Filter by profession, search by name or item ID, or enter a **Budget** in gold. Click the coin button to use your current balance.
- Select a recipe and change **Crafts** to see total materials, output, fees, profit, and margin for a batch. The list still compares one craft at a time.

### Preview a recipe before buying it

Switch **Learned** to **Unlearned** to explore new recipes, or choose **All**
to compare them with recipes you know. Look for **[U]** in the list.

When WTP can match a teaching item to an Auctionator price, **Recipe price**
appears in the details. It's for reference only. Learning costs never change
profit, ROI, or budget results. Check whether your character can obtain and
learn the recipe before buying it.

### Installation

1. Install **Auctionator** for World of Warcraft: Forever. WTP uses it for auction prices.
2. Close the game. Download the WhatsTheProfit addon ZIP from CurseForge and extract the `WhatsTheProfit` folder into `World of Warcraft\_forever_\Interface\AddOns\`.
3. Check that the file is at `_forever_\Interface\AddOns\WhatsTheProfit\WhatsTheProfit.toc`, with only one WhatsTheProfit folder.
4. Start the game and enable both addons in **AddOns** on the character selection screen.

### First use

1. Open each profession once on your character so WTP can read its recipes.
2. **Before each profit analysis, run a Full Scan in Auctionator at the Auction House.** Wait for it to finish.
3. Type `/wtp` and click **Refresh** to reload saved prices. Refresh doesn't start a scan. The footer shows the last completed Full Scan WTP observed for your realm and faction, in local time.
4. Select a recipe to inspect the numbers. Clear **Profitable only** to see losses or enable **Show incomplete** to investigate missing prices.

### How to read the estimates

WTP values materials at auction prices, even if you gathered them yourself
or already have them in the bank. You can sell those materials instead of
crafting with them. The budget filter includes the one-time cost of missing
reusable tools for one craft. Tool purchases stay separate from crafting profit.

Estimates assume all output sells at the displayed price. Even after a scan,
some prices may be old or missing. Check demand, available quantities, and
the auction fee before investing. WTP never buys or crafts anything for you.

Some recipes may be excluded when the game doesn't provide enough information,
when materials have alternatives, or when the result can't be traded.
Hover over the summary at the bottom of the window to see why.

### Commands

- `/wtp` — Open or close the window.
- `/wtp elixir` or `/wtp 9187` — Search by name or item ID.
- `/wtp settings` — Adjust the auction fee and price age warning.
- `/wtp reset` — Restore the window position.
- `/wtp help` — Show command help.

### Credits

Developed by Kacttus Software. Auction prices come from Auctionator.
Recipe item mappings are derived from What's Training? by Sveng.
The original MIT notice is included with the data.

WhatsTheProfit is free and open-source software licensed under the
GNU General Public License version 3 only (GPL-3.0-only).
