# Runtime boundaries

The product TOC loads Fees.lua and Economy.lua into the private namespace
provided by WoW. Neither module registers events, creates frames, calls
Auctionator or writes global or saved data. An offline caller supplies the
same namespace. Lua 5.1 is the compatibility baseline for offline checks.

## Data flow

1. Runtime.lua starts a debounced scan when a profession opens or changes.
   Professions.lua checks the active profession and reads 20 IDs per pass.
   It retries pending data and cancels on close, combat or context change.
   RecipeCatalog.lua indexes normalized recipes by ID and input/output item.
   Missing inputs, ambiguous slots and unknown yields never imply free inputs.
   Each per-character book retains skipped IDs with a reason. A scan that
   loses previously learned IDs or usable recipes cannot replace the book.
   Intentional unlearning and profession replacement need reconciliation
   before release. The catalog resets on build, locale or schema changes.
2. Integrations/Auctionator.lua reads v1 prices and age in days. The update
   callback invalidates the session cache. A positive quote expires after
   five minutes even without an event. Missing quotes are retried on demand.
   The preview batches unique item IDs and abandons mixed revisions. It
   does not distinguish item variants. Link quotes use separate cache keys.
3. Economy.evaluate produces a fresh estimate without changing inputs.
   Fees owns the rounding rule and legal increments. Keep display formats
   and localized labels outside the engine.
4. Analysis.lua reads item data and prices in batches of 20 while the
   window is open. It evaluates 20 recipes per step and swaps in only
   completed snapshots. Confirmed pickup-bound and quest outputs are
   excluded when binding data is available. The list reuses estimates
   for filters and sorts. ID-level prices do not distinguish variants.
5. The UI is created on demand. Twelve recycled rows share a scroll offset.
   Recipe selection uses IDs. Four reusable material rows scroll separately.
   Changing the number of crafts only reevaluates the selected recipe.
   Account preferences and character filters are stored separately.

The diagnostic addon uses its own TOC and account log. These observations
are evidence for integration tests, never a production price or timer cache.
The UI build owns /wtp and the optional keybinding. Legacy diagnostic builds
have their own commands. No external database is bundled.
