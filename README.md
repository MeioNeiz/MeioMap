# Meio Map

Hover a zone on the world map: its level range and the fishing, herb and ore skill it needs.

For WoW Forever. Each part has its own switch.

![Duskwood's map with the mouse on The Darkened Bank: before, only the area name; with Meio
Map, "Levels 18-30" and "Fishing 150" under it](docs/before-after.png)

## What it does

The world map tells you what the zone under your mouse is good for.

- On a zone's own map: its level range under the area name, coloured for your level
- The fishing skill that lands every catch there, on zone and continent maps: green when
  yours is enough, red when not
- With Herbalism or Mining: the skill the zone's herbs and ore need ("Herbs 50-125
  Ore 1-155"), green when you can gather them all, yellow for some, red for none

![Twilight Grove in Duskwood hovered by a herbalist and miner: "Levels 18-30, Fishing 150,
Herbs 50-125, Ore 1-155", coloured for your skill](docs/gather.png)
- The areas of a zone you have not discovered yet ("Unexplored Addle's Stead, Raven Hill,
  Raven Hill Cemetery +5"), for exploration credit and the Legacy talent point
- Each map keeps its zoom and position when you switch maps, close the map, reload or log
  out
- Turns on the game's own player and cursor coordinates once; switch them off any time
- A waypoint arrow at the top of the screen: Shift-click a map pin, pick a result in the
  map search or type `/meiomap way 42.5 71.7 westfall`; it shows the yards and time left
  and clears when you arrive (drag to move, right-click clears)
- A search box on the map's top bar finds a zone, dungeon or flight master

Settings: Esc > Options > AddOns > MeioMap, or `/meiomap`. New extras start off.
Hovering a cave or city district shows the zone it sits in.

- `/meiomap levels on|off`: level ranges
- `/meiomap fishing on|off`: fishing skill
- `/meiomap gather on|off`: herb and ore skill
- `/meiomap explore on|off`: areas left to explore
- `/meiomap zoom on|off`: remembered zoom
- `/meiomap coords on|off`: coordinates; `/meiomap tenths on|off`: 42.7 or 43
- `/meiomap fade on|off`: the map fades while you move (the game's own option)
- `/meiomap arrow on|off`: waypoint arrow; `/meiomap search on|off`: map search
- `/meiomap way <x> <y> [zone]`: set a waypoint; `/meiomap way clear`: clear it
- `/meiomap reset`: everything back to defaults
- `/meiomap help`: these commands

New and off for now: unexplored parts of each zone map drawn in a bluish grey, so you
still see where you have been. Try it with `/meiomap reveal on` (`/meiomap tint off` for
full colour) and say on GitHub if anything looks wrong.

Also new and off for now: `/meiomap dungeons on` shows Blizzard's map of the dungeon you
are in when you press M, turned to your level, with its bosses and a tick for each kill
(`/meiomap dungeon <name>` opens any dungeon); `/meiomap entrances on` marks dungeon and
raid entrances on zone and continent maps. With dungeon maps on, `/meiomap position on` adds
an arrow where you are, dots for party members and a skull where you killed each boss; it
shares your spot with your group. `/meiomap smooth on` makes the mouse wheel zoom
the world map in small, eased steps, keeping the spot under the mouse in place.

## Install

Use your addon manager (CurseForge, Wago), or unzip a GitHub release into
`World of Warcraft\_forever_\Interface\AddOns` and restart WoW fully.

## Feedback

Bugs, ideas or just a thumbs up: leave a comment on the CurseForge or Wago page you got it from. [GitHub issues](https://github.com/MeioNeiz/MeioMap/issues) are welcome too.

## More Meio addons

[Meio Trainer Compare](https://www.curseforge.com/wow/addons/trainercompare) | [Meio Next Stop](https://www.curseforge.com/wow/addons/leavebutton) | [Meio Auto Rank](https://www.curseforge.com/wow/addons/meio-autorank) | [Meio Meter Hover](https://www.curseforge.com/wow/addons/meterhover) | [Meio Alts](https://addons.wago.io/addons/meioalts) | [Meio DPS](https://addons.wago.io/addons/meiodps) | [Meio Nameplates](https://addons.wago.io/addons/meioplates) | [Meio Hub](https://addons.wago.io/addons/meiohub) | [Meio Pets](https://addons.wago.io/addons/meiopets) | [Meio Stats](https://addons.wago.io/addons/meiostats) | [Meio Bags](https://addons.wago.io/addons/meiobags) | [Meio Fixes](https://addons.wago.io/addons/meiofixes) | [Meio Flight Times](https://addons.wago.io/addons/meioflighttimes) | [Meio Tooltips](https://addons.wago.io/addons/meiotooltipfold) | [Meio Autorun](https://addons.wago.io/addons/meioautorunturn) | [Meio Mail](https://addons.wago.io/addons/meiomail) | [Meio QoL](https://addons.wago.io/addons/meioqol) | [Meio TSM Browse](https://addons.wago.io/addons/tsmbrowse) | [Meio Shards](https://addons.wago.io/addons/meioshards) | [Meionomics](https://www.curseforge.com/wow/addons/meionomics) | [Meio Spike Check](https://addons.wago.io/addons/meiospikecheck) | [Meio BiS Extras](https://addons.wago.io/addons/meiobisextras) | [Meio Buff Thanks](https://addons.wago.io/addons/meiobuffthanks) | [Meio Flare Fixes](https://addons.wago.io/addons/meioflarefixes) | [Meio Flare Questie](https://addons.wago.io/addons/meioflarequestie) | [Meio Deaths](https://addons.wago.io/addons/meiodeaths) | [Meio Ding](https://addons.wago.io/addons/meioding) | [Meio Dungeons](https://addons.wago.io/addons/meiodungeons) | [Meio Errors](https://addons.wago.io/addons/meioerrors) | [Meio Escort](https://addons.wago.io/addons/meioescort) | [Meio Guild Race](https://addons.wago.io/addons/meioguildrace) | [Meio Notes](https://addons.wago.io/addons/meionotes) | [Meio Quests](https://addons.wago.io/addons/meioquests) | [Meio Rares](https://addons.wago.io/addons/meiorares) | [Meio Rolls](https://addons.wago.io/addons/meiorolls)

## Licence

[MIT](LICENSE)
