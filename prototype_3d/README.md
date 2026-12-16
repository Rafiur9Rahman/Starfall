# The Reading Room

Double-click **Play 2.5D Shop.cmd** at the project root. To run it from Godot 4.7.2, open `prototype_3d/shop.tscn` and press **F6**. The room is built when the scene starts. Use a standalone game window for fullscreen testing. Project Manager **Run** and **F5** continue to open the 2D campaign.

| Control | Action |
| --- | --- |
| WASD, arrows, D-pad or left stick | Walk in eight directions |
| Hold Shift or controller B | Run |
| Wheel or + and − | Zoom in and out |
| C | Toggle between 30° and 36° |
| 0, Home or middle mouse | Restore the initial view |
| F11 or Alt+Enter | Toggle fullscreen for this session |
| Escape | Leave fullscreen, then close the preview |

This is a movement and visual prototype. Mara is seated in the waiting area. The archive stairs, reading desk and other props have no gameplay interactions yet. The prototype uses the existing movement bindings and accessibility preferences. It does not start a campaign.

## How to tune it

- `oracle.gd` holds walk speed, run speed, stride and the collision radius. The character faces four ways, moves freely, and advances the walk cycle with distance travelled. `oracle_art.gd` draws the poses once at startup.
- `shop.gd` sets the spawn point, room perimeter and camera limits. `atmosphere.gd` controls shadow strength, lighting and embers.
- `shop_mesh.gd` converts coordinates from the 1672 × 941 concept into Godot metres. At the default view, a point with ground coordinates `x,d` and projected height `h` appears at pixel `(x,d-h)`. The same floor coordinates define solid footprints, so the height of a backrest never determines how close you can stand.
- `back_wall.gd`, `parlour.gd` and `reading_desk.gd` contain the geometry, atlas landmarks and colliders. `floor.gd` and `oak.gdshader` fill in the floor behind the objects. Most painted surfaces retain their original highlights. The floor and carpets receive live lighting and shadows.

The approved illustration is the texture atlas. Visible sections are mapped to individual 3D surfaces, with thin cutouts for details such as leaves, Mara and the quill. The camera has a limited tilt because the painting only shows one side of the shop. Free rotation would need additional art for hidden surfaces.

## Checks

Run these commands from the project root in PowerShell. The second check opens a window, switches to fullscreen and back, and saves PNGs to Godot's user data folder.

```powershell
$godot = "$HOME/Desktop/Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path . --fixed-fps 60 --scene res://prototype_3d/check.tscn
& $godot --path . --fixed-fps 60 --scene res://prototype_3d/check.tscn -- --capture
```
