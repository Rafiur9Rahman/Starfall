# Starfall planning library

Start with the [eight-phase release plan](../STARFALL_RELEASE_PLAN.md), the
[current handoff](../../HANDOFF.md) and [development log](../STARFALL_DEV_LOG.md).
The game here is the existing Godot 4.7.2 release, with one region, eight
settlements, solo play and up to four players together. The newer plan takes
precedence over the earlier [roadmap](../STARFALL_ROADMAP.md) and the historical
four-release outline. The pictures show design ideas unless labelled as game captures.

## First journey to Suncrest

- [World Atlas](Starfall-World-Atlas.pdf) · Page 2 locates the capital. Pages 3–4
  trace the first walk and Suncrest. Page 11 connects the region. Page 15 sets out
  the build order. Use the [painting](Starfall-World-Map.png) or the
  [single-page map](Starfall-World-Map.pdf) for orientation.
- [Design notebook](../../ideas.txt) · Read sections 6–8 for routes, town identities
  and residents. The south stile, bakehouse court and white sails should tell a
  traveller where they are. Bess mills grain here. The apple farm stays in Starfall.
- [Town 1 playtest plan](Starfall-Town-1-Playtest-Plan.pdf) and
  [illustrated town guide](Starfall-0.13.0-Town-guide.html) · The guide opens
  offline in a browser. Use the existing streets, signs and controller prompts
  as a visual baseline. Check the capital again on the return trip.
- [Concept book](Starfall-Concepts-01.pdf) · Eight early design studies. Use
  the guild, food and travel ideas for visual continuity. Combat, dungeons
  and property remain later phases.

A first trip should work in both directions without accepting a job. Check save
and resume on the road and after arrival. Have one friend stay in the capital
while another travels. Each player sees their own nearby scenery. The host
keeps a single shared state. See the distant traveller section of the release
plan before extending the simulation.

## Design and research

- [Everyday stories](../STARFALL_EVERYDAY_TOWN_STORIES.txt),
  [NPC lives and friendships](../STARFALL_NPC_LIVES_AND_FRIENDSHIPS.txt)
  and [town secrets](../STARFALL_TOWN_SECRETS.txt).
- [Adventuring parties and loot](../STARFALL_ADVENTURING_PARTIES_AND_LOOT.txt)
  and the [dungeon notebooks](../STARFALL_DUNGEONS/00_START_HERE.txt).
- [Camera research](../STARFALL_CAMERA_RESEARCH.md), [town research](../STARFALL_TOWN1_RESEARCH.md),
  [early playtest notes](../STARFALL_PHASE1_PLAYTEST.md) and [performance measurements](../performance/).
- [Project context](../../STARFALL_CONTEXT.txt), [game file map](../../room_3d/README.md)
  and [test commands](../../tools/astra/README.md). Use disposable profiles for tests.

This folder is for development. Keep its Godot import exclusion in place.
