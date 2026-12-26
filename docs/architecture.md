# Runtime boundaries

The product TOC loads Fees.lua and Economy.lua into the private namespace
provided by WoW. Neither module registers events, creates frames, calls
Auctionator or writes global or saved data. An offline caller supplies the
same namespace. Lua 5.1 is the compatibility baseline for offline checks.

## Data flow

1. Runtime.lua starts a debounced scan when a profession opens or changes.
   Professions.lua checks the active profession and reads 20 IDs per pass.
   It retries pending data and cancels on close, combat or context change.
   RecipeCatalog.lua indexes normalized learned recipes by ID and input/output
   item for the original preview. Each book also stores an optional unlearned
   group with its own count, normalized recipes and exclusion reasons.
   Only a confirmed false learning flag enters that group. Unavailable
   unlearned schematics are excluded until a later scan. Older books remain
   usable for learned estimates and require a rescan for discovery.
   Missing inputs, ambiguous slots and unknown yields never imply free inputs.
   Each per-character book retains skipped IDs with a reason. A scan that
   loses previously learned IDs or usable recipes cannot replace the book.
   On login, world entry, skill changes and combat exit, check ownership
   through GetProfessions and GetProfessionInfo, including sparse slots.
   Two matching absence checks three seconds apart retire a book. Failed
   reads and changes between checks leave it active. The inactive book stays
   in character storage until a new complete scan replaces it. Its recipes
   and filter are removed from the active view. A build, locale or schema
   change resets the catalog.
2. Integrations/Auctionator.lua reads v1 prices and age in days. The update
   callback invalidates the session cache. A positive quote expires after
   five minutes even without an event. Missing quotes are retried on demand.
   The preview batches unique item IDs and abandons mixed revisions. It
   does not distinguish item variants. Link quotes use separate cache keys.
3. Economy.evaluate produces a fresh estimate without changing inputs.
   Fees owns the rounding rule and legal increments. Keep display formats
   and localized labels outside the engine.
4. Analysis.lua selects the profession and learning status before collecting
   unique item IDs. It reads item data and prices in batches of 20 while the
   window is open. It evaluates 20 recipes per step and swaps in only
   completed snapshots. Confirmed pickup-bound and quest outputs are
   excluded when binding data is available. The list reuses estimates
   for searches, budgets, profit filters and sorts. Learning costs are
   excluded. ID-level prices do not distinguish variants. Resolve tool
   requirements per pass from client item IDs, the known Philosopher's
   Stone or a matching item name. Bank-inclusive ownership is independent
   of readiness. Missing tools with an eligible binding use Auctionator
   quotes, once per item. Unresolved requirements block active budgets.
5. The UI is created on demand. Twelve recycled rows share a scroll offset.
   Recipe selection uses IDs. Three reusable material rows scroll separately.
   Changing the number of crafts only reevaluates the selected recipe.
   Account preferences and character filters are stored separately.

The diagnostic addon uses its own TOC and account log. These observations
are evidence for integration tests, never a production price or timer cache.
The UI build owns /wtp and the optional keybinding. Legacy diagnostic builds
have their own commands.

## Auctionator full scan history

The Auctionator 360 v1 database callback covers searches as well as full
scans. Saved scan timestamps record starts, including failed attempts.
The adapter uses the optional internal event bus solely to observe the
completion events exposed by FullScan and IncrementalScan. In the latter
mode Auctionator emits ScanComplete only for a full browse scan. This
interface can change. Missing events or registration failures leave price
queries independent of scan tracking.

WTP stores the completion time in account settings by region, realm and
faction, even with the window closed. No auction rows are retained. The
footer cannot recover scans that completed before observation began.
Item quote age and completeness remain independent of scan history.

## Teaching item index

`Data/RecipeItems.lua` contains 671 ID mappings derived from the installed
What's Training? 12.1.1 addon by Sveng (CurseForge project 324944).
The source is the twelve profession files in `Crafting/Recipes/Camelot`.
The generated file includes the original MIT license and copyright notice.
WTP does not load What's Training? at runtime.

Run `python tools/generate_recipe_items.py "<path to WhatsTraining>" --check`
to verify the index. Omit `--check` to regenerate it. The generator checks
the reviewed license and data hashes, reads only records with an explicit
unbound teaching item and output, and rejects duplicate spell IDs. Review
the input format, provenance and license before updating the pins.

The catalog checks the profession, recipe and output IDs against the client
before returning the teaching item. Only the selected detail panel requests
its Auctionator quote. A missing match, confirmed bound item, invalid price
or explicitly inexact quote hides the line. This observation never enters
the analysis snapshot, budget, sorting or calculations. Neither availability
nor eligibility to learn the recipe can be inferred from a stored quote.
