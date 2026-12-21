# Starfall · From the training yard to the two clearings

**0.16.1 · Godot 4.7.2 · one to four players · protocol 34**

Start at the inn or carry on from a previous save. Practice beside the
Suncrest road is optional. Your wallet, Item Box space, guild
status and background do not affect the equipment you can try.

With a controller, face a post or the sparring partner. Gold brackets show
the target your weapon follows as you move. Mint corners indicate a raised
shield. Turn away to release the target. Aim and attack keep your camera
zoom. A **Blocked** message means your cut or shot reached the shield.

## Start on Windows

1. Extract **Starfall-0.16.1-Windows-x64.zip** into a new folder.
   Read **START HERE.txt**. Keep **Starfall.exe** beside **Starfall.pck**.
   Back up your normal profile before launching. The regular build shares
   your saves with the project. The old training ZIP still uses its own slots.
2. Choose **New Game** with **A**. Choose a look, name and outfit. Select
   **Next**. **B** returns to the previous screen without making a save.
   Confirm a background or choose **Decide later** to begin. Use
   **Continue Saved Game** to reopen a journey.
3. On foot, press **Start**. Select the training yard, five presses of
   Down in solo and four in co-op. The first shortcut checks you out
   and saves your position. For the included breakfast, take the gold
   key first and order downstairs between 07:00 and 11:00.
4. To walk there, take the key, head downstairs, check out at reception
   or at the exit with **A**, then follow the teal banners past the guild. Cross
   North Bridge and turn left at the training sign before Sheep Gate.
   When returning with flour from Suncrest, walk back past the yard before
   using the shortcut again.

The Windows playtest saves in
`%APPDATA%\Godot\app_userdata\Starfall North Bridge playtest`. It will
start empty the first time. The regular checkout still uses `Oracle Inc`.
Back up the entire original directory first if testing an older save.
With all games closed, use **copies** of the chosen solo JSON and its
backup in an empty test profile. The first slot is `starfall_market.json`.
Other slots use `starfall_market_N.json`. Copy the corresponding `.bak`
file if present. Keep guest keys private. Avoid switching an upgraded
save back to an older game version.

**Source alternative** — Extract **Starfall-Combat-source.zip** to a
writable folder. Drag the standard Godot 4.7.2 Windows executable onto
**Play Starfall.cmd** or place it beside that file and double-click the CMD.
Its own profile lives under **Playtest data**. On Linux, import
`game/project.godot` with the standard 4.7.2 editor and press F5.
The source bundle includes the working game, sound resources and shaders.
It runs without Python, the reference project or any downloaded assets.

## First five minutes

| Try this | Xbox-style pad | Keyboard and mouse | Look for |
| --- | --- | --- | --- |
| Face the red target on the short white line | Up on D-pad | 1 | Sword forward, red shield on left arm. Repeat to remove or restore the shield. |
| Make a single cut, then two, then three | Tap RT once per cut | Left click once per cut | Opposite diagonals, then a chop over the hood. The target counts each hit once. Wait for recovery between attempts. |
| Defend in the ring to the left | Face the attacker and hold LT | Hold right mouse | Blue shield deflects your sword. Watch the warning. Your own red shield can catch the return cut. Release to drop guard. |
| Get through | Move behind the shield or wait for **Open** | Same | The partner loses poise. A blow from the side can also get past you. |
| Try Willowbank | D-pad Right | 2 | Low carry. Repeat to switch between back sling and magical formation in the left hand. The device remembers. |
| Aim at a target | Turn the right stick toward it. LT holds aim. | Right mouse and mouse movement | Hold RT or left mouse to draw. Release for a travelling arrow. Turn away to aim freely. |
| Try Nightfall | D-pad Down | 3 | Hold and release the same way. Watch the free hand create the circle. The bolt leaves the centre. |
| Cancel or put away | Click left stick | C | Cancel a draw. At rest, stow. With a bow stowed, RT draws it again or a second click returns it. |
| Reset practice | X | F | Restores targets, the shared partner and your poise. Recall a nearby horse first. |

For a side view of the blade, stop on the white line and nudge the
right stick left. In **Assisted** the camera moves over the sword arm
to show the point during a straight approach. Choose **Manual** or
reduced motion to keep a centred view.

Move with the left stick or WASD. **B / Shift** runs. **LB / RB** or
the mouse wheel zooms. **R3 / middle mouse** centres the view. **D-pad
Left / H** whistles for an owned horse. **A / E** interacts. **Y / I**
opens the Item Box. **View / M** opens the map. **Start / F2** pauses
solo. Release both triggers after a menu, kit change or reconnect before
starting a new action. **Esc** releases the mouse in the yard. Click
once to recapture it, then press again to attack.

The painted edge marks the practice area. Walk out or mount up to return
the loaners. Ordinary clothing, accessories and rain gear return. Spare
arrows and charges are free. Poise recovers automatically. The normal
clock, meals and rest still matter. No equipment, attack or projectile
survives a restart. Your position, belongings and journey do.

## First field trip

Take either path back out of the yard and cross Sheep Gate. Open
**View / M**, zoom out with **LB / −** and pin a trail. Approach on
foot. You can try both without taking a job. **X / F** picks up a find
in these clearings. It never resets an encounter.

1. Turn left onto the marked dirt trail to **Bellhorn Glade**. Watch from the mint stones. A
   feeding animal leaves a Moonbell near its muzzle. Walk up to collect
   it. Keep clear of the gold flowers protecting the nest. If you hear a
   warning, back out of the ring. Hitting one Bellhorn alerts the herd.
2. Just past the cart on **Cart Lane**, follow the eastbound dirt trail to
   **Ember Camp**. Borrow a staff with **Down**, point towards a
   moving goblin, hold **RT** and let go. Switch to the sword and shield
   with **Up**, release the triggers and hold **LT** facing an attacker.
   Walk sideways out of a red arc to dodge. Strike when you see **Open**.
3. Take a dropped Ember badge. The first player to collect a find keeps
   it. A full Item Box leaves it in the world. Sell a Moonbell for
   **19 Copper** or a badge for **34 Copper** at a market counter.
4. For a breather step back past the stones. At zero Poise you regain
   your footing on the approach, keeping your goods and money. Take the
   road out, save and return. A disturbed pack remembers the fight.
   Defeated members return at intervals after several game hours away.

## A second player

Use the same protocol **34** build on each device. On a trusted private
network one player chooses **Host a game**. Use **Start** to find the
private address. A friend chooses **Join a game** and enters it. Keep
the port off the public internet.

The host resolves all damage. Players can see one another's gear, shots
and impacts. Try passing in front of a shot. Friends, horses, residents
and travellers on the main roads are safe. In the yard you can hit
the two straw targets and the sparring partner. The partner can take
temporary poise from an armed trainee. **X** resets the shared yard for
everyone. The host keeps each player's private possessions and progress.
Leave one player indoors while a visitor goes to the camp. Check that a
late join sees the same survivors and that two people cannot take the
same drop. Rejoin in a different order and inspect each Item Box.

## What to judge on hardware

- Can you queue two cuts naturally, then add the overhead only when intended?
- Can you read the warning and brace with LT at your normal camera distance?
- Does aiming feel steady on your stick? Compare the two carries and the staff
  circle while moving. Try switching while RT is still down.
- Listen for wood on an actual hit, metal on a block and silence on a missed
  impact. Check that the charging hum ends cleanly.
- Compare two PCs on a private network. Check short stalls, reconnecting
  during a draw and leaving the yard on horseback.

For the build commands, previous save formats and evidence, see
[HANDOFF](../HANDOFF.md), [portable checks](../tools/astra/README.md#portable-checks)
and the [development log](STARFALL_DEV_LOG.md). Lasting injuries, guild
butchering and dungeon growth remain future work.
