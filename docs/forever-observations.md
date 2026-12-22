# Forever client observations

These manual checks used Forever 1.60.1.71542, interface 16001, enUS and
Auctionator 360. Counts describe one character and the IDs returned by the
open profession. Repeat on other builds before extending these conclusions.

## Profession scan after UI reload

| Profession | Skill | IDs checked | Learned | Unknown learning state | Timer candidates | Recipe timer errors |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Leatherworking (165) | 250/300 | 594/594 | 38 | 0 | 0 | 0 |
| Alchemy (171) | 300/300 | 197/197 | 20 | 0 | 0 | 0 |

All 594 Leatherworking entries returned output IDs. None produced Refined
Deeprock Salt (15409). Treat Salt Shaker (15846) as a candidate item
transformation outside this recipe list. Validate the use requirements,
consumption and yield separately. No active transmute was observed.

## Banked Salt Shaker

With one tool counted including bank and zero in bags, item cooldown data
changed across checks. The duration was 255600 seconds (71 hours) at the
bank and remained available away from it during that UI session. After
another UI reload away from the bank the same count remained, but start,
duration and enabled were all zero. The previous observation implied about
55 hours 10 minutes remaining at the time of that screenshot.

An all-zero response in this state cannot establish readiness. Keep tool
ownership separate from timer availability. For a future per-character
cache, convert a valid remaining interval to an absolute expiry at observation
time. Label cached estimates and do not replace them with ambiguous zeros.
The account-wide probe log is not a character-specific timer cache.

In the follow-up check, reopening the bank restored the timer. It was
still readable immediately after closing the bank. Both readings showed
zero in bags, one including the bank, start 230671.153, duration 255600
seconds and enabled 1. The unchanged start indicates the same cooldown.
This check does not establish how long the client retains the timer or
whether a fresh login restores it without opening the bank.

## Integration preview on the same character

Both professions registered automatically. Alchemy normalized 20 of 20
learned recipes and Leatherworking normalized 38 of 38. Repeated automatic
summaries appeared during profession updates. The preview now suppresses
unchanged summaries and retains the recipe indexes on identical rescans.

Of 58 recipes, 54 had estimates, 23 were positive and four lacked prices.
With a 50 gold limit, 52 remained and 21 were positive. Two recipes had
unverified requirements and none exceeded the budget. For recipe 11467,
1017 + 435 + 643 = 2095 copper. Sale 2044 less simulated fee 103 gives
a 154 copper loss, -7.35% ROI and a 2206 copper break-even. This check
validates the simulation against the displayed quotes, not a sale receipt.

After UI reload the character save contained both books (20 and 38 usable
recipes). The same unfiltered counts were observed. At one gold, 48 entries
remained, including 20 positive estimates. Four lacked prices, four exceeded
the limit and two were classified as unchecked requirements first. These
buckets are exclusive. Both transmutes also exceed one gold in materials.

| Recipe | Inputs (copper) | Gross | Simulated fee | Operating profit | Break-even |
| --- | ---: | ---: | ---: | ---: | ---: |
| Arcanite (17187) | 2644 + 99000 | 180000 | 9000 | 69356 | 106994 |
| Legionite (1317279) | 4067 + 179296 | 239999 | 12000 | 44636 | 193014 |

Both entries list Philosopher's Stone as a type 1 requirement. The catalog
also contains a recipe producing item 9149. Knowing that recipe alone does
not establish tool ownership.

## Remaining checks

- Compare successful auction receipts against fees, rounding, allowed
  price increments and returned deposits. Verify grouped item buyouts.
- Observe an active transmutation and any shared timers during normal play.
- Verify Salt Shaker requirements, material consumption and output on use.
