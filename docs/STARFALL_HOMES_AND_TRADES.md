# South Quay · Homes and trades

_26–27 December 2026, Godot 4.7.2. Private review checkpoints on `phase8-9/homes-and-trades`._

The [release plan](STARFALL_RELEASE_PLAN.md) still has eight broad phases.
We are trying its last one, **A world of your own**, in smaller playable
steps. **8 · A home of your own** covers the first home. **9 · Make a
living** is the working name for a first trade and general store. The rest
of the region, customisation, wider travel, optional stories and polish
stay on the roadmap. No campaign, Guild card or combat is required here.

## 8 · A home of your own · 0.21.0

The playable code is `5ba2186`. The private ZIPs list the full revision
in `START HERE.txt`. The cottage book says **Your lease** until you
hold a permanent key.

Try the private Clover Row playtest. It has its own save folder. Use the
same version on all four machines. A checkout started from Godot still
uses the normal game profile. Back that up in full before an upgrade.

### Walk home

1. Choose **New Game** and any origin, or continue a character. A new
   guest can collect the bedroom key, go downstairs and check out at the
   Sleeping Stag as usual. You can also keep a booking.
2. **View / M** opens the atlas. Pin **Clover Row · Homes** with **A / E**.
   The route crosses the river, then heads towards the south waterfront.
   Turn east along the promenade. Clover, Primrose, Mallow and Poppy
   have striped shades, a paved step and a little sign among the flowers.
   Pick a free apple at the first flowerbed if you arrive hungry.
3. **A / E** reads the terms at an available door. The next page shows
   your Coin, the price, what would be left or how much is missing, and
   the checkout day for a lease. Back out with **B / Esc** to keep your
   money. Confirm, open the latch again and walk through. Your last zoom
   carries through the door in both directions. Switch off entrance
   guidance for a manual turn.
4. **X / F** opens the cottage book inside. Arrange a chair, store it,
   undo, then sit down. Try a lamp after dark. At the foot of your own
   bed use **A / E** to rest, then again to get up. The shared clock
   continues while you rest. Your inn key, chest and breakfast stay with
   the inn.
5. Leave through the door. Follow **Home · [name]** on the first atlas
   page to come back. Try exiting to the title inside and using Continue.
   Buy from the cottage book whenever you have the balance.

### What it costs

| Choice | Coin | What to expect |
| --- | --- | --- |
| Rent | 6 Silver | Two nights. Checkout at 11 am on the listed day. |
| Buy | 4 Gold 2 Silver less rent already paid | Permanent. No rent or automatic deductions. |
| Two chairs and a table | Included | Yours to keep and arrange after the first claim. |
| Quayside fern | 1 Silver 2 Copper | Comes to cottage storage. |
| Glass lamp | 2 Silver 5 Copper | A movable pool of light. |
| Map cabinet | 4 Silver | A furnishing. Your private Item Box remains separate. |

One Gold is 100 Copper. The 5 Gold starting wallet covers an outright
purchase. For a gentler start, rent, stay with friends, or keep the
money for other plans. If you start with an empty purse, collect shells
at the water's edge. Pin **Starfall Harbour** and look just north of the
pin for a glint beside the railing opposite the boat with a purple
sail. One shell comes back after 20 seconds.
Other players can pick up their own straight away. At Ink & Quill,
stand at the desk, press **Y / I** for the shop and **RB / PgDn** for
**Sell**. Five shells earn the first 6 Silver. Six two-night leases
can be followed by a final payment that buys the home.
Anyone can trade without an adventurer's card.

Each character can hold one of the four addresses. Every Copper of rent
counts towards the next purchase, even after moving. When just 6 Silver
remains, the last payment buys the home. There is no auto-renewal.
Ending a lease early packs up the room without a cash refund. Checkout
packs the layout, stored pieces and any mantel item together, even if
your Item Box is full. The next home unpacks them. **X / F** at a house
sign also lets you collect a packed keepsake if you have space.

### Make it yours

- In **Arrange furniture**, choose a piece. Follow the half-metre floor
  plan with the D-pad or WASD, or click a square. Hold **LB**, **Tab**
  or the **right mouse button** for an overhead view. You can still
  move and turn the piece. Release to return to your own camera and
  the plan before placing. **X / R** turns a quarter. **A / E** places it,
  **Y / T** stores it and **B / Esc** leaves it alone. The bright edge
  on the plan is the front. The red preview explains what is in the way. The placement
  check runs again on the host.
  Undo covers one layout change, including storage.
- Hang a flower print from Skyglass Studio or put a find from the
  Underways on the mantel. One actual item leaves your Item Box.
  If the box fills up later, the piece stays put until there is room.
- A fresh key is private. With friends in the session, lend a visitor key
  for company or a helper key for arranging furniture. Only the owner
  controls the money, bed, belongings and spare keys. Returning friends
  keep their access when they change seats. Recall one key online, or
  recall all keys including those of absent friends. Revocation and
  checkout end the visit safely on the quay. If someone rearranges
  the room while you're away, a blocked spot or a cut-off passage
  brings you back to the cottage entrance instead.

### Scope and review

Use the combined 0.22.0 playtest for regular sessions. The older
0.21.0 checkpoint preserves the original housing milestone. If you
compare that one, wait for each lease offer and dismiss it before
opening a map or bag. A late offer can otherwise take input behind
the map. Some chair layouts beside a cabinet or the door can trap
the player or select the latch. The party badge can cover Fullness.
Give Toma room on the right on the way to Ink & Quill. The combined
build fixes these cases.

These are four small homes on existing plots. Each has a fixed bed,
fire, wall art, windows and rugs. Six movable pieces and a single mantel
stand are the first collection. A household has one title holder. Larger
plots, joint deeds, building rooms, selling an owned house, free placement,
recolouring, tabletop dressing and additional types of property are future
ideas. In a long-lived co-op world four permanent owners can fill the row.
A new guest in that world can visit or use the Stag.

Check readable signs and costs at 1280 × 720, a right-stick turn in both
camera modes, the near wall when seated, returning after expiry, and
revocation while a friend is arranging. Compare entering at close and far
view distance. Listen to rain from inside. See the
[file map](../room_3d/README.md#clover-row-file-map) and
[repeatable checks](../tools/astra/README.md#clover-row-checks).

## 9 · Make a living · 0.22.0

_27 December 2026 · Quay Stores · Story 30 · hosted 29 · protocol 41_

The playable code is `69e3b83`. The private **Starfall Quay Stores
playtest** includes the cottages. It uses a separate save folder.
Keep a group on the same build. Existing worlds in a source checkout keep
their own clock, houses, wallets, merchandise, Guild claims and shafts.
On first upgrade this counter is free.

### One shift on South Quay

1. Any origin can work a shift. Take the Stag key and leave the inn.
   Gather a free orchard apple near the Stag or Clover Cottage. Pin
   **Quay Stores · Trade** with **View / M**. Follow the trail south to
   the green and cream awning just west of Clover Row. The red building
   beside it is the packing shed. Use the paired doors with gold stars.
2. Use **A / E**, then walk through. The middle till has all the choices.
   Walk up to either side to go straight to the rack or the shelf.
   **A / E** selects. **B / Esc** goes back. A click works too.
   Select **Take this shift** and confirm. No deposit or Guild card.
3. At the **Drying rack**, slice one apple. The tray takes six seconds
   while the world runs. The batch stays put until you bag it or cancel.
   Bag three batches to halve the time for the next one. Anybody can
   use a personal tray between shifts. There is no origin requirement.
   Apple rings also restore 24% fullness.
4. In **My stock & prices**, pick **Apple rings**, then **Stock one**.
   Set a tag of **1 Silver 8 Copper**. Back up twice and open the sign.
   Try **Serve in person**. Watch the door. At the till, read Willa’s
   order, check the price and confirm. Look for a missing bag on the
   shelf and a matching one in her hand.
5. Close the sign. In **My till & receipts**, read the entry and choose
   **Take earnings**. Check the balance before confirming. Hand the shift
   back so a friend can take over. Take unsold goods back from **My stock**
   now or later. Inventory limits also apply to a return.

### What sets the price

| Goods | Tags in Copper | Source |
| --- | --- | --- |
| Apple rings | 12, 16, 18, 22 | Dry one orchard apple |
| Trail nuts | 6, 8, 10, 12 | Toma |
| Honey biscuit | 14, 18, 20, 24 | The Honey Loaf |
| Sea shell | 10, 12, 16, 20 | A shore find |

Each visible unit comes out of a player’s Item Box. Stock up to three
per bay. Close the sign to change your tags or shelf contents. Other
players can pay any posted tag. The keeper can’t buy their own goods.
Stand a step back to see all four tags or use **A / E** at the shelf.
A customer sees the price, wallet, remaining balance or shortage and
whether they have space. Only the keeper can draw from the till. If the
wallet has limited room, the rest stays in the till. The five latest
entries and lifetime totals survive a change of shift. A receipt tells
you who paid and whether the keeper, a helper or the honesty bell
served Willa. The till after that payment and the amount still in it
today can differ.

### Willa’s lunch break

Willa packs fruit at the shed. She starts with 6 Silver 4 Copper.
Four fresh apples arrive each day. Pay her 1 Silver per apple through
the rack. Her crate in the window shows what’s left. The day brings
fresh fruit, and her purse grows only when someone pays her.
The apple quote shows her balance before and after the purchase.
From an empty purse she needs two apple sales to afford even a
12 Copper bag. The same purse and daily order cover all four keepers.

A free orchard apple sold as rings for 18 Copper earns all 18.
If you buy the apple for 10, 8 Copper is profit. Even two top-price
lunches from gathered fruit pay 36 of the 60 Copper needed for rent.
This is extra income. The harbour and town stalls still work on days
when Willa has already eaten.

The counter runs **07:00–19:00**. Willa packs for four town minutes,
then can set out from **08:00 to 18:30**. Rain at the planned departure
adds fifteen minutes and slows the walk. She buys at most one bag a day,
up to 1 Silver 8 Copper if her purse allows. At the counter she waits
up to 45 town minutes. With the **Honesty bell** she can pay by herself
after nine minutes. Either way she needs a real bag and an open sign.
A sale to a friend can take the last one first. An unsuccessful trip
can lead to one retry after a half-hour break. Closing time ends the
shift. Time passes while the world is open.

A customer opening the shop doors leaves the latch under your control.
Use **A / E** before crossing. If a quote arrives while your map or
bag is open, the host discards it. Ask again at the counter.
If a save warning stays on screen after a payment, the change is in
memory. Restore write access and retry the save before closing the game.

### Try with friends

Lend a helper key, go home and let your friend serve. Helpers can operate
your sign and serve Willa. Their key gives them no right to your till,
tray, prices or unsold goods. Revoke one online key or recall all keys,
including those of absent friends. A keeper who leaves early keeps the
shift until handback or 19:00. Guests returning to a different seat keep
their own rights, stock, experience, receipts and money.

After a sale to Willa, go home to a cottage you rent or own. Use **X / F**
and read **A note from Willa**. The date follows her last purchase from
you. Only the keeper can read it. It never changes friendship or Coin.

This first shop has a shared counter, one kind of craft, four lines of
goods and one resident customer. Willa’s short route is a local lunch
break. The boats, shed interior, other occupations, commercial properties
and wider customer schedules remain future work. The homes, town vendors,
Guild and Underways still run independently. Try leaving the sign on the
honesty bell, going to Clover Row and checking the till on your return.

See the [file map](../room_3d/README.md#quay-stores-file-map) and
[repeatable checks](../tools/astra/README.md#quay-stores-checks).
