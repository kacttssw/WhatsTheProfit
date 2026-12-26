# AH Only calculation guide

All totals are integer copper. One gold is 10,000 copper. These estimates
assume all inputs are available at the quoted price and all output sells.
An asking price supplies no evidence of demand. Market depth, cooldowns,
actual sales and expired listing losses are outside this model. No deposit
is deducted or included in capital. The player may need extra cash to post.

## Example

Within the addon namespace, the following hypothetical quotes give 34 silver
operating profit, 42.5% ROI and a break-even price of 8,422 copper.

```lua
local recipe = {
    output = {itemID=9187, minQuantity=1, maxQuantity=1, tradable=true},
    reagents = {
        {itemID=8838, quantity=1},
        {itemID=3821, quantity=1},
        {itemID=8925, quantity=1}
    }
}
local quotes = {
    [8838]={unitPrice=3500, ageDays=0}, [3821]={unitPrice=4000, ageDays=0},
    [8925]={unitPrice=500, ageDays=0}, [9187]={unitPrice=12000, ageDays=0}
}
local result = WTP.Economy.evaluate(recipe, quotes, {
    crafts=1, feeBps=500, rounding="ceil", priceStep=1, maxAgeDays=2
})
local fits = WTP.Economy.withinBudget(result, 500000)
```

## Rules

- Count every required material at auction value even if owned, gathered,
  sold by a vendor or craftable. Material cost sums quantity times unit
  price across the batch. Fixed yields can omit maxQuantity. A larger
  maximum sets variableYield and uses the minimum for the scenario.
- Gross revenue equals crafts times minimum yield times sale unit price.
  Apply one commission to the entire batch. Net revenue subtracts the fee.
  Net profit subtracts materials from net revenue. Per-unit and per-craft
  averages can be fractional copper. Keep them unrounded until display.
- ROI is 100 times net profit divided by materials, omitted for zero cost.
  Margin uses gross revenue as denominator. Both use operating profit.
- Optional tools are distinct entries such as `{itemID=15846, owned=false}`.
  Buy each missing tool once. Owned tools require no new investment.
  Unknown ownership or missing purchase prices leave capital and project
  profit unknown. Project profit subtracts investment from operating profit.
  An unknown requirement also blocks capital. The window still shows a
  known operating profit with a warning. Show incomplete controls rows
  where the operating profit itself cannot be calculated.
- Required capital includes all batch materials and new tools. An options
  budget sets affordable for that batch. The list filter withinBudget
  compares one craft plus new tools, even for a batch estimate. Nil or
  empty string disables the filter. Zero is an active limit. Unknown
  capital fails an active filter. Affordability alone says nothing about
  profit, readiness or actual availability.

## Fee simulation

Default feeBps is 500 (5%). Valid rates are integers from 0 to 9,999 basis
points. Default rounding is ceil to avoid understating the simulated fee.
Alternatives are floor and nearest (half up). Default priceStep is 1 copper.
These are provisional test settings pending Forever receipt validation.
The engine flags an offStep quote and preserves its observed value.

Break-even is the smallest positive multiple of priceStep whose batch
net revenue covers materials, excluding reusable investments. Binary
search uses the same rounded fee as the estimate. For the observed
elixir inputs of 1,018 + 435 + 643 copper and sale at 2,044 copper,
ceil gives a 103 copper fee and a 155 copper loss. Nearest gives a
102 copper fee and a 154 copper loss. Neither was a confirmed sale.

## Incomplete data

- An estimated result may include warnings. stale and unknownAge are sets
  keyed by item ID. Age is stale above maxAgeDays only when configured.
  Missing age is distinct from zero days. An omitted tradable flag sets
  tradabilityUnknown. A confirmed bound output returns notTradable.
- Missing prices produce incomplete with a missing ID list. Independent
  totals remain available, including break-even without a sale quote or
  operating profit without a tool quote. Missing materials block profit.
- Zero or negative quotes, malformed inputs and unsafe magnitudes return
  invalid with a reason. Inputs and monetary totals are capped at
  900,000,000,000 to keep basis-point arithmetic exact in Lua 5.1.
  An unrepresentable break-even also returns overflow.
