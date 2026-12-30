# Starfall

A 3D fantasy RPG for one to four players. Wake up at The Sleeping Stag,
follow the white sails to Suncrest or spend the afternoon with friends in Lantern Market.

[World atlas (PDF)](docs/reference/Starfall-World-Atlas.pdf) · [World map (PNG)](docs/reference/Starfall-World-Map.png) · [Town 1 playtest plan (PDF)](docs/reference/Starfall-Town-1-Playtest-Plan.pdf)

## Combined playtest · 0.24.1

[Dungeon travel and trials](docs/STARFALL_DUNGEON_TRAVEL.md) brings the [Armoury](docs/STARFALL_ARMOURY.md) to the [Halls and Watch](docs/STARFALL_HALLS.md) world. Open **Trials** at the title. Use matching 0.24.1 clients for multiplayer. The private playtest has its own profile.

## South Quay · 0.22.0

This branch includes [four homes and a general store on South Quay](docs/STARFALL_HOMES_AND_TRADES.md).
Try both with the **Quay Stores** playtest. You can make a living,
keep a room at the inn or take the road to the other seven settlements.
The [Guild](docs/STARFALL_GUILD.md) and [Underways](docs/STARFALL_UNDERWAYS.md)
remain optional. See the [handoff](HANDOFF.md) for the matching builds,
test routes and limitations.

Keep every member of the party on the same build. Private playtests
have separate save folders. Running this checkout in Godot upgrades
ordinary saves. Back up the whole profile before switching versions.

## Regular release · Living World

**Phase 5, version 0.17.0** supports solo play or a host and up to three friends.

| Your device | Read online | Download Word | Standalone game from your host |
| --- | --- | --- | --- |
| Windows PC | [Windows guide](docs/players/Starfall-Windows.md) | [Windows DOCX](docs/players/Starfall-Windows.docx?raw=true) | `Starfall-0.17.0-Windows-x64.zip` |
| Mac | [Mac guide](docs/players/Starfall-Mac.md) | [Mac DOCX](docs/players/Starfall-Mac.docx?raw=true) | `Starfall-0.17.0-macOS-Universal.zip` |

**Already played?** Close the game and [back up your saves](HANDOFF.md#saves-and-multiplayer)
before starting. Regular desktop builds and the project share your normal profile.
The private Living World playtest has separate saves.

- **With a desktop ZIP**, extract the whole folder and read **START HERE.txt**.
  Open **Starfall.exe** beside **Starfall.pck** on Windows or **Starfall.app**
  on Mac. Each package includes the game engine and its platform guide.
- **From GitHub**, **Code → Download ZIP** gives you the source. Extract it,
  import `project.godot` in [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/)
  and select **Run**. Use the standard edition.

## Meet a travelling resident

The post leaves town even when you stay home. Open the menu with **Start / F2**
and choose **Road book**. Pin **Ink & Quill** and find Rue in his red coat
before 08:15. Arrange to meet at the oven and follow the stone road north.
Look for Rue beside Bess around 16:40. Rain can change the timing.
[More encounters across the kingdom](docs/STARFALL_LIVING_WORLD.md)

## Explore the map

Open **View / M** and zoom out twice with **LB / −** for the kingdom.
Page right on the D-pad to go from the eight towns to the eight wild
clearings, then the eight rest stops. Use Up / Down to select a row.
Press **A / Enter** to set or replace a pin and **B / Esc** to leave the map.
[Roads, landmarks and distances](docs/STARFALL_HIGHROADS.md)

For a safe run, stay on stone. Leave Starfall west for Mossbell, east for
Tideglass, south for Driftlight or north for Suncrest. The northern trip
is 1.08 km from North Bridge to the village oven. Residents travel between all eight towns.
Deliveries stock counters in Cinderstep, Mossbell and Tideglass.
Many outlying buildings still have exterior views only.

For a fight, look for a danger sign and turn onto a dirt trail on foot.

- **Bellhorn Glade** lies to the left beyond Sheep Gate. Watch a Bellhorn
  feed and press **X / F** beside the Moonbell it leaves behind. Give the
  gold flowers a wide berth. The herd guards its nest.
- **Ember Camp** is east of Cart Lane. Turn onto the signed dirt trail past
  the cart. Watch the goblins patrol before moving past the orange stones.
  Step out of a red arc or face the swing with your shield. Collect badges
  after a fight.

Borrow a sword and shield with **D-pad Up**, a bow with **Right** or a
staff with **Down**. The markings give you room to equip before fighting.
For practice use **Start / F2 → Visit North Bridge training yard**.
[Controller guide and route](docs/STARFALL_COMBAT_PLAYTEST.md)

The desktop shortcut runs the checkout it was built for. If you keep a
second folder for this branch, start the game from **that folder** with
F5. Full Git checkouts share the Windows profile. [Back up your saves](HANDOFF.md#saves-and-multiplayer)
before changing versions. Use the [separate controller playtest](HANDOFF.md#separate-controller-playtest)
to try Living World with a fresh profile.

For a fresh Windows checkout, extract both Godot 4.7.2 Windows executables
to your desktop and run this once in PowerShell from the project folder.

```powershell
.\tools\starfall\build_launcher.ps1 -DesktopShortcut
```

The main scene is
`room_3d/room.tscn`. Choose **New Game** for a separate solo save or
**Continue Saved Game** to select a life. Changing clothes does not start
over. Choose **Host a game** or **Join a game** for co-op.

## The first trip north

Take the teal banners along the east side of the Adventurers’ Guild and
through the arch. Cross **North Bridge** for free. The lamp job is optional.
Press **A / E** at the bridge notice to mark **Suncrest Oven**, or open
**View / M** and zoom out once with **LB / −** to see the whole trip.

Follow the paving past Sheep Gate. Turn right at the fork for the
parked cart or left for the pond and bench. Both lanes meet at the trough.
Pass Pine Rest, Bluebell Hollow and Beacon Rise. Go straight at Three Ways. Bess, the miller by the oven,
can send you home with flour. Take it to **reception at The Sleeping Stag**
for **1 Gold** once per character. A full Item Box is fine.

## Your first evening

Both backgrounds begin at The Sleeping Stag with **5 Gold** in a new life.
The choice is free. An existing character keeps their balance. Look in the
upper right during a conversation to see what you can afford.

From the title or pause menu, choose **Settings** to switch **Fullscreen**
or **Reduce motion** on or off. These choices stay on this device. **F11**
also toggles fullscreen. **Quit** is on the title screen.

Choose **Adventurer** for the blue beacon on the Northern Road or **Citizen**
to carry supper from Honey Loaf to the lodge. Each pays 1 Gold once. You can do both
in either order. **Decide later** keeps your options open. Use **F2** or
**Start** and choose **Journal** to sign up, switch jobs or stop tracking.

Collect the key beside the book, leave your bedroom and take the stairs down
to reception. Press **A / E** to open the door and push forward when
ready. The view follows the corridor and stairs. Right stick or mouse takes
over, **R3** returns behind you and **LB / RB** adjusts zoom.
After your stay, check out at reception or at the front door.
Acorn and Moon cost 7 Silver
after checkout. Oak and Sun cost 1 Gold. Each new booking needs one
payment. Luggage is free at reception. A key includes breakfast at
07:00–11:00 once per day. Sit down and press **F / X** for service.

At **25% Fullness** you lose the ability to sprint. Eat a snack in your
Item Box or sit down for a meal. At zero, find food within three minutes
or wake up at Lantern Hospital. Save your money by gathering fruit.
Sleep upstairs to replenish Rest. Each old Coin is now worth one Gold.
One Gold equals ten Silver, and each Silver equals ten Copper.

**M / View** opens your map. Use the arrows or D-pad and **Enter / A** to
set or replace a waypoint. **X** clears it. Close with **B / Esc**. At a shop, face the door, open it and
walk through when ready. Choose **Settings → Camera style → Manual** to keep
your chosen outdoor zoom, or **Assisted** to move past obstacles.
**Doors & stairs** can be switched off separately.

| Destination | What to try |
| --- | --- |
| Lantern Market | Look for Mara inside Honey Loaf if it rains. Take a seat and order with F / X. |
| Adventurers’ Guild | Read the note with F / X or open the door with E / A. Try a contract with friends. |
| Artisan Row | Ask Oriel for a flower print or see Dain’s cosmetic sword and shield. |
| Windmill Farm | Buy one horse for 8 Gold. Use H / D-pad Left to call or recall it. Hold Shift / B to gallop. |
| Willow Bridge | Climb the west steps at sunset. Wait by the gold star to watch the ferry. |
| The town gardens | Meet Pella in the market and Kit on Artisan Row. Bring a journal. |
| Observatory Museum | Take a star chart to Nico at Lantern Hospital. |
| Starfall Harbour | Look for Zella and Lyra’s spare chair at Tide & Tea tonight. |
| The Sleeping Stag | Return to the cloth by the fire. Each patch has a letter tucked away. |

Walk with **WASD**, look with the **mouse**, interact with **E**, open
your Item Box with **I** and open the menu with **F2**. Controller players use
both sticks, **A**, **Y** and **Start**. See the [full guide](room_3d/README.md).

## Play together

Use the same build on a trusted private network. Keep the game port
off the public internet.

1. One player chooses **Host a game**. Press **F2** or controller **Start**
   to see the host's private IPv4 address.
2. Friends choose **Join a game**, enter the address and select **Connect**.
3. To return, the host chooses **Continue hosting** on the same computer.
   Friends choose **Rejoin last host**.

The host keeps the shared save. Closing the host pauses the world.
Solo progress stays separate. See [controls, saves and multiplayer](room_3d/README.md)
for details.

## Development

- [Eight phases for one kingdom](docs/STARFALL_RELEASE_PLAN.md)
- [Current status and desktop packaging](HANDOFF.md)
- [Scene and script guide](room_3d/README.md#development-notes)
- [Controller and regression checks](tools/astra/README.md)
- [Design notebook](ideas.txt), [roadmap](docs/STARFALL_ROADMAP.md) and [development log](docs/STARFALL_DEV_LOG.md)
- [Sound and music credits](room_3d/audio/SOURCES.md)

Everyone in a party needs version **0.17.0**, protocol **36**.
The [desktop build instructions](HANDOFF.md#desktop-packages) cover both platforms.
Keep your whole save folder, including the guest key, private.

The [historical checkpoint](https://github.com/Rafiur9Rahman/Starfall/tree/4cf2cc29463e2574bcc00a795a0129b2297d2197)
preserves the retired 2D campaign and 2.5D prototype.
