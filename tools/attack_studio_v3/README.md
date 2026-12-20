# Phase 3 combat reference

This is the approved source for the sword, shield, shortbow and staff poses.
The playable game still starts from the repository's root project.godot.
This reference project is isolated from the main import with .gdignore.

From this directory, run the following with Python 3, NumPy and Godot 4.7.2.

```sh
python3 make_sound.py
godot --headless --path Studio -- --verify
godot --path Studio -- --shield
```

The first command builds the original sound banks from source. The reference
uses six unchanged character files from the Suncrest checkpoint for repeatable
animation comparisons. Adapt the poses to the live model and gameplay clock.

- Cinderbell uses one, two or three taps. The blade leads with the cutting edge
  on both diagonals. The third strike drops from above the hood. Contact frames
  are 40, 76 and 117 at 60 Hz. Preserve the branch windows at 51 and 87.
- The shield sits on the left forearm. Raise it against a threat and lift for the
  overhead hit. The reference drill supplies the timing for pose review only.
- Willowbank uses a choice of back carry or a magical Item Box draw into the
  left hand. Both use the same low hold and B4 draw.
- Nightfall holds the staff still. The free hand forms a vertical circle ahead
  of the caster. Release the projectile from the centre of the circle.

The reference has a fixed training partner. The game needs actual directional
guarding, attack timing and collision at the player's current position.

## Game audio

Run these commands from the repository root with a disposable Godot profile.
Only a change to the approved synthesis requires a new bake.

```sh
python3 -B tools/attack_studio_v3/make_sound.py
python3 -B tools/attack_studio_v3/bake_game.py
godot --headless --path . --script res://tools/attack_studio_v3/bake_game.gd
```

The offline split verifies the original stereo mixes before isolating the
impact stems. The Godot step checks every saved resource against the PCM
bytes. The playable project consumes those resources directly and never
loads this nested project. Run `node tools/astra/check.mjs combat` to exercise
the game. The standalone verifier above covers the approval reference.
