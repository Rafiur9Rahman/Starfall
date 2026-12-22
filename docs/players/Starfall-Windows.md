# Starfall for Windows PCs

[Download the Word guide](Starfall-Windows.docx?raw=true)

**Living World 0.17.0** supports one player or a host and up to three friends. Everyone needs the same version. Windows and Mac players can share a town.

## Open the game

**Already played Starfall?** Before you open the new version, back up your saves as shown under **Keep your progress**. The private Living World playtest saves separately.

1. Get **Starfall-0.17.0-Windows-x64.zip** from the host for your 64-bit Intel or AMD PC. The game engine is included.
2. Right-click the ZIP, choose [Extract All](https://support.microsoft.com/en-us/windows/experience/storage-filemanagement/zip-and-unzip-files) and pick a new folder. Open the extracted folder and double-click **Starfall.exe**. Keep **Starfall.pck** beside it.
3. This build is unsigned. Only open a copy you trust. If Windows blocks it, check with the sender. If the game reports a missing pack, extract the whole archive again.

**Using the source?** Download the [GitHub project](https://github.com/Rafiur9Rahman/Starfall/tree/master) with **Code → Download ZIP**. Extract it and import **project.godot** in [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (Windows x86_64, standard edition). Select **Run** in Project Manager. Skip this step if you have the game ZIP.

## Join friends or host a town

Use the same trusted home network. From different homes, connect through a private network such as [Tailscale](https://tailscale.com/docs/features/sharing) first. Use the host’s address on that network. The host must keep the game open while you play.

**Host.** Choose **Host a game**. Press **F2** or controller **Start** and share the private IPv4 address shown under **Host address** with your friends.

**Guest.** Choose **Join a game**, enter just the host’s IPv4 address (numbers and dots) and select **Connect**. If the menu remembers another address, choose **Other host**. For your multiplayer character, choose **Settings → Co-op look** before joining.

**Save and return.** Guests can choose **Leave game**. The host chooses **Save and stop hosting** to pause the world. Next time the host chooses **Continue hosting** on the same computer. Guests choose **Rejoin last host** from their original profiles.

**Can’t connect?** Check the host is still playing, the town has a free slot and everyone is on version 0.17.0 (protocol 36). Check that your firewall allows Starfall on the trusted private network. Keep UDP 24736 off the public internet.

## Your first morning

**Start solo.** Choose **New Game**, pick a look and a name, then choose **Next**. Pick Adventurer, Citizen or Decide later. **Continue Saved Game** returns to a solo slot. Your solo character and the host’s world save separately.

**The Sleeping Stag.** You wake at 07:00 with 5 Gold. Take the key beside the open book. For breakfast, sit downstairs and press **F** or **X** before 11:00. Check out if asked, open the front door with **E** or **A**, then walk through.

**Find Rue.** Open the menu and choose **Road book**. Mark **Ink & Quill** and follow the dots to the courier in red. He usually leaves around 08:15. If you miss him, pin **Suncrest oven** and follow the stone road north over North Bridge. Dirt trails lead into danger.

## Controls

| Action | Keyboard and mouse | Xbox-style controller |
| --- | --- | --- |
| Walk and run | WASD, hold Shift | Left stick, hold B |
| Look and zoom | Mouse, scroll wheel | Right stick, LB or RB |
| Talk or use, second action | E, F | A, X |
| Map, Item Box | M, I | View, Y |
| Menu, back | F2, Esc | Start, B |
| Sword, bow, staff | 1, 2, 3 | D-pad Up, Right, Down |
| Attack, aim or guard | Left click, right click | RT, LT |

**Map.** Zoom out twice with **minus** or **LB** for the kingdom. Choose a place with the arrows or D-pad and press **Enter** or **A** to pin it. You can change your pin before closing the map.

**Try the training yard.** Open the menu and choose the North Bridge training yard. Select the sword again to toggle your shield. Tap attack for each cut. With a bow or staff, hold attack and release to fire.

**Camera.** In **Settings**, choose **Manual** to keep control of outdoor zoom or **Assisted** to move closer near obstacles. You can also toggle **Fullscreen** there.

## Keep your progress

Close the game. Press **Windows + R**, paste the path below and press **Enter**.

`%APPDATA%\Godot\app_userdata\Oracle Inc`

Copy the entire **Oracle Inc** folder to a safe place. It holds your local saves and guest key. Never send the folder to another player. The host’s backup also contains the shared world.
