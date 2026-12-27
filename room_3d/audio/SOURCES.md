# Starfall sound credits

## Music

Music by [RandomMind](https://opengameart.org/users/randommind). Each of the eight original OpenGameArt releases below listed [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/) when checked on 17 December 2026. The game uses the downloaded MP3s without re-encoding. Playback settings trim lead-in silence, balance levels and crossfade between pieces.

| Cue | Track and licence page | Download and local source name |
| --- | --- | --- |
| lament | [Fantasy — Lament for a Warrior’s Soul](https://opengameart.org/content/fantasy-lament-for-a-warriors-soul) | [fantasy-lament-for-a-warriors-soul.mp3](https://opengameart.org/sites/default/files/Lament_for_a_Warriors_Soul_REUPLOAD.mp3) |
| moon | [Fantasy — Rising Moon](https://opengameart.org/content/fantasy-rising-moon) | [fantasy-rising-moon.mp3](https://opengameart.org/sites/default/files/Rising_Moon_0.mp3) |
| exploration | [Medieval — Exploration](https://opengameart.org/content/medieval-exploration) | [medieval-exploration.mp3](https://opengameart.org/sites/default/files/Exploration_0.mp3) |
| harvest | [Medieval — Harvest Season](https://opengameart.org/content/medieval-harvest-season) | [medieval-harvest-season.mp3](https://opengameart.org/sites/default/files/harvestseason_2.mp3) |
| market | [Medieval — Market Day](https://opengameart.org/content/medieval-market-day) | [medieval-market-day.mp3](https://opengameart.org/sites/default/files/Loop_Market_Day_0.mp3) |
| dance | [Medieval — Minstrel Dance](https://opengameart.org/content/medieval-minstrel-dance) | [medieval-minstrel-dance.mp3](https://opengameart.org/sites/default/files/Minstrel_Dance_0.mp3) |
| bard | [Medieval — The Bard’s Tale](https://opengameart.org/content/medieval-the-bards-tale) | [medieval-the-bards-tale.mp3](https://opengameart.org/sites/default/files/The_Bards_Tale.mp3) |
| inn | [Medieval — The Old Tower Inn](https://opengameart.org/content/medieval-the-old-tower-inn) | [medieval-the-old-tower-inn.mp3](https://opengameart.org/sites/default/files/The_Old_Tower_Inn.mp3) |

To rebuild the music, download the files to a separate directory using the names shown in the last column. Set `$music` to that directory. The importer verifies source hashes before writing any resources.

```powershell
& $godot --headless --path . --script res://tools/audio/music.gd -- $music
```

## Town life

The following nine Freesound recordings were marked [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/) on their individual source pages when checked on 17 December 2026. Thanks to the recordists and actors, including [AderuMoro](https://www.youtube.com/user/AderuMoro) for the innkeeper’s greeting.

| In game | Creator and recording | Source file |
| --- | --- | --- |
| Lantern Market | nicoproson · [CROWD village square.wav](https://freesound.org/people/nicoproson/sounds/648483/) | [648483.mp3](https://cdn.freesound.org/previews/648/648483_457982-hq.mp3) |
| The Starling and Sleeping Stag | SignatureSoundsOrg · [Walla_Wetherspoons_The_Counting_House_Dundee_Scotland_01](https://freesound.org/people/SignatureSoundsOrg/sounds/872737/) | [872737.mp3](https://cdn.freesound.org/previews/872/872737_19205925-hq.mp3) |
| Clock chimes | Kalomina · [Church Bell.wav](https://freesound.org/people/Kalomina/sounds/611469/) | [611469.mp3](https://cdn.freesound.org/previews/611/611469_13526313-hq.mp3) |
| Artisan Row | ldezem · [Anvil - Lokomo 125 kg - Hammer on 16mm steel 4 times](https://freesound.org/people/ldezem/sounds/386107/) | [386107.mp3](https://cdn.freesound.org/previews/386/386107_1655965-hq.mp3) |
| Zella’s drum | cabled_mess · [Frame drum_oneshot_RAW_01.wav](https://freesound.org/people/cabled_mess/sounds/345622/) | [345622.mp3](https://cdn.freesound.org/previews/345/345622_5450487-hq.mp3) |
| Mara (alto) | mvVoiceActing · [Small village Hobbit/Elf girl RPG greeting/goodbye/ect sounds](https://freesound.org/people/mvVoiceActing/sounds/368386/) | [368386.mp3](https://cdn.freesound.org/previews/368/368386_3298571-hq.mp3) |
| Toma (tenor) | theuncertainman · [Greetings (NPC, British Male)](https://freesound.org/people/theuncertainman/sounds/429038/) | [429038.mp3](https://cdn.freesound.org/previews/429/429038_6492957-hq.mp3) |
| Innkeeper (bass) | AderuMoro · [Hello-female friendly professional.wav](https://freesound.org/people/AderuMoro/sounds/213282/) | [213282.mp3](https://cdn.freesound.org/previews/213/213282_1118942-hq.mp3) |
| Nell (bright) | FunnyVoices · [hello, can I help you - Australian female voice.wav](https://freesound.org/people/FunnyVoices/sounds/546058/) | [546058.mp3](https://cdn.freesound.org/previews/546/546058_12187251-hq.mp3) |

The two crowd loops combine different excerpts from each location, with a two-second crossfade. The bells use a single church strike. Three steel plate impacts make up the smith’s phrase. The drum and voices are trimmed single performances. All clips are filtered, levelled and converted to 24 kHz PCM. The cue names in parentheses preserve the original filenames.

## Orchard Stables

The horse answers on dismount with [Horse(snort)_2.wav by o_ciz](https://freesound.org/people/o_ciz/sounds/475479/), [CC0](https://creativecommons.org/publicdomain/zero/1.0/) on 20 December 2026. The [HQ MP3](https://cdn.freesound.org/previews/475/475479_7009965-hq.mp3) has SHA-256 `dce1343f04d414e521eeb0edaf52084926b4df069f0ef85ff1465337cdc431fd`. The two whistle melodies are generated locally in `horse_whistle.gd`. To rebuild the filtered mono snort from the MP3 saved as `$sources/475479.mp3`, run the commands below.

```powershell
ffmpeg -i "$sources/475479.mp3" -ac 1 -ar 24000 -af 'highpass=f=65,lowpass=f=8600,volume=9dB,afade=t=in:d=0.006,afade=t=out:st=0.485:d=0.079' -n "$prepared/snort.wav"
& $godot --headless --path . --script res://tools/audio/stable.gd -- $prepared
```

## Weather, wildlife, footsteps and objects

These 22 source pages also listed their recordings under [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/) when checked on 17 December 2026. The links in the last column point to the exact Freesound HQ files used for editing. Each file is listed once even when it supplies multiple sounds.

| In game | Creator and recording | Source file |
| --- | --- | --- |
| Blackbird | richwise · [Blackbird (isolated)](https://freesound.org/people/richwise/sounds/811988/) | [811988.mp3](https://cdn.freesound.org/previews/811/811988_1481531-hq.mp3) |
| Chest lid | The_Frisbee_of_Peace · [Wooden Chest Open.wav](https://freesound.org/people/The_Frisbee_of_Peace/sounds/573654/) | [573654.mp3](https://cdn.freesound.org/previews/573/573654_6614920-hq.mp3) |
| Coins | Wastefield · [Two falling coins - Short](https://freesound.org/people/Wastefield/sounds/692071/) | [692071.mp3](https://cdn.freesound.org/previews/692/692071_15046244-hq.mp3) |
| Door opening and closing | shaunhillyard · [Door Closing and Opening](https://freesound.org/people/shaunhillyard/sounds/830497/) | [830497.mp3](https://cdn.freesound.org/previews/830/830497_4759831-hq.mp3) |
| Grass footsteps | Fission9 · [Hiking Boot Footsteps on Grass](https://freesound.org/people/Fission9/sounds/521587/) | [521587.mp3](https://cdn.freesound.org/previews/521/521587_9395330-hq.mp3) |
| Keys | Joao_Janz · [Keys Jingling 1_1](https://freesound.org/people/Joao_Janz/sounds/485110/) | [485110.mp3](https://cdn.freesound.org/previews/485/485110_9961300-hq.mp3) |
| Leaves overhead | teadrinker · [wind_forest_08_strong_l_01.wav](https://freesound.org/people/teadrinker/sounds/403051/) | [403051.mp3](https://cdn.freesound.org/previews/403/403051_338690-hq.mp3) |
| Lighting a candle | dpusetic · [Match Strike](https://freesound.org/people/dpusetic/sounds/365037/) | [365037.mp3](https://cdn.freesound.org/previews/365/365037_4993372-hq.mp3) |
| Locked door | loganzsound · [Light Wood Door Handle Shake](https://freesound.org/people/loganzsound/sounds/873141/) | [873141.mp3](https://cdn.freesound.org/previews/873/873141_16682330-hq.mp3) |
| Lodge fireplace | RyanKingArt · [Fireplace Fire Crackling](https://freesound.org/people/RyanKingArt/sounds/717579/) | [717579.mp3](https://cdn.freesound.org/previews/717/717579_11069322-hq.mp3) |
| Open-air wind | worthahep88 · [Light Wind 2.wav](https://freesound.org/people/worthahep88/sounds/319207/) | [319207.mp3](https://cdn.freesound.org/previews/319/319207_3443504-hq.mp3) |
| Rain | soundrecorder7 · [Light Rain](https://freesound.org/people/soundrecorder7/sounds/167034/) | [167034.mp3](https://cdn.freesound.org/previews/167/167034_2328971-hq.mp3) |
| Reception bell | AlaskaRobotics · [service bell ring](https://freesound.org/people/AlaskaRobotics/sounds/221515/) | [221515.mp3](https://cdn.freesound.org/previews/221/221515_1282865-hq.mp3) |
| River current | Antonio_Lai · [River](https://freesound.org/people/Antonio_Lai/sounds/517419/) | [517419.mp3](https://cdn.freesound.org/previews/517/517419_6891806-hq.mp3) |
| River shallows | SamsterBirdies · [Small brook, stream, water sound](https://freesound.org/people/SamsterBirdies/sounds/584269/) | [584269.mp3](https://cdn.freesound.org/previews/584/584269_5487341-hq.mp3) |
| Robin | JohnsonBrandEditing · [Bird, Robin Isolated](https://freesound.org/people/JohnsonBrandEditing/sounds/434024/) | [434024.mp3](https://cdn.freesound.org/previews/434/434024_3229685-hq.mp3) |
| Rug footsteps | sturmankin · [carpet_16a_trekkingshoes_walk.wav](https://freesound.org/people/sturmankin/sounds/271930/) | [271930.mp3](https://cdn.freesound.org/previews/271/271930_4181170-hq.mp3) |
| Sitting and standing | WilliamJMeyer · [FOLEY_Wooden chair adjustments_1.wav](https://freesound.org/people/WilliamJMeyer/sounds/465687/) | [465687.mp3](https://cdn.freesound.org/previews/465/465687_8769399-hq.mp3) |
| Stone footsteps | Fission9 · [Hiking Boot Footsteps on Stone](https://freesound.org/people/Fission9/sounds/521590/) | [521590.mp3](https://cdn.freesound.org/previews/521/521590_9395330-hq.mp3) |
| Turning a page | pierreluclandry · [Turning a page in a book](https://freesound.org/people/pierreluclandry/sounds/840192/) | [840192.mp3](https://cdn.freesound.org/previews/840/840192_14540612-hq.mp3) |
| Watering plants | Ultra-Edward · [Watering Plants](https://freesound.org/people/Ultra-Edward/sounds/839096/) | [839096.mp3](https://cdn.freesound.org/previews/839/839096_16786392-hq.mp3) |
| Wood footsteps | sturmankin · [wood_18a_trekkingboots_walk.wav](https://freesound.org/people/sturmankin/sounds/273365/) | [273365.mp3](https://cdn.freesound.org/previews/273/273365_4181170-hq.mp3) |

The five stereo loops use two-second equal-power crossfades. The river combines a flowing river and a quieter brook. Blackbird and robin recordings each supply four mono phrases. Six separate boot contacts per surface play in random order without immediate repeats. The door recording supplies both the opening and closing sounds. The interaction cues are trimmed, filtered and levelled individually. The clip timings and the expected source hashes are in `tools/audio/prepare_world.py`.

## Rebuilding effects and ambience

The native `.res` files ship with the game. Playing needs no connection, downloads or Python. Only rebuild when changing audio. Save the linked HQ files under the numeric names above, outside the game project. Each preparation script checks the SHA-256 of each source before editing. If a hash changes, review the recording and its licence again.

Use Python with NumPy, SciPy and SoundFile for the preparation scripts. In PowerShell, set `$sources` and `$prepared` to separate absolute directories and `$godot` to the Godot console executable. From the project root run

```powershell
# Weather, birds, footsteps, fire and interaction sounds
python tools/audio/prepare_world.py $sources $prepared
& $godot --headless --path . --script res://tools/audio/bake.gd -- $prepared
& $godot --headless --path . --script res://tools/audio/interactions.gd -- $prepared

# Town life and voices
python tools/audio/prepare_town.py $sources $prepared
& $godot --headless --path . --script res://tools/audio/town_life.gd -- $prepared

# Starfall original synthesis. Rehearsal, supper and hoof impacts on stone or turf.
& $godot --headless --path . --script res://tools/audio/foley.gd
```

## Training yard

The loaner kit uses original Starfall synthesis from Attack Studio v3.
The ten 48 kHz stereo PCM banks supply the sword and shield variations,
two bow carries, staff and seamless hold. Offline baking separates swings
from contacts so the game can choose a hit, a shield or a miss in real time.
The game reads only the 15 bundled AudioStreamWAV resources in `combat/`.
Reproduction steps are in `tools/attack_studio_v3/README.md` in the repository.

## Opening film

The game plays the silent Theora picture with two independently controlled
Vorbis loops. The music is a 45-second arrangement of RandomMind’s **Medieval
— Harvest Season** (CC0, linked above). The title edit uses the phrase beginning
at 152.55 s, an overlap between matching bars, a slight change of speed and
an envelope. Gameplay still uses the original recording.

The ambience edit is made from this project's existing CC0 recordings.
It uses the leaves, blackbird and robin at dawn, the village crowd at the
market, both river recordings, wind on the road, voices and a fire in the inn
and the light rain at night. The sources and recordists are listed above.
The separate viewing copy mixes these same stems. No recorded player voices,
outside footage or live profiles were used. See `docs/STARFALL_OPENING.md`
for the camera route and rebuild instructions.
