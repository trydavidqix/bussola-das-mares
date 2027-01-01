<div align="center">

<img src="docs/images/cover.webp" alt="A boy in a cape and his small monkey run along a beach towards a painted blue sea" width="100%">

# Tide Compass

### The needle is stuck. It only ever points one way.

**A painted 3D sea adventure about a boy, his monkey and a strange old compass.**<br>
Sail between four islands. Climb, glide and dive. Wake things that should have stayed asleep.

[![Tests](https://github.com/trydavidqix/tide-compass/actions/workflows/tests.yml/badge.svg)](https://github.com/trydavidqix/tide-compass/actions/workflows/tests.yml)
![Godot 4.8](https://img.shields.io/badge/Godot-4.8-1f8a83)
![PC](https://img.shields.io/badge/PC-Windows-1f8a83)
![Status](https://img.shields.io/badge/status-in%20development-d98b2b)

**[Trailer](#trailer) · [The game](#the-game) · [Play it](#play-it) · [Work with us](#work-with-us) · [Contribute](CONTRIBUTING.md)**

</div>

## Trailer

<a href="https://cdn.jsdelivr.net/gh/trydavidqix/tide-compass@main/docs/video/trailer.mp4"><img src="docs/images/trailer.webp" alt="Trailer: the boy fights a stone creature, sails, glides over a river, rides a zip line and boards a ghost ship" width="100%"></a>

<div align="center">

**[▶ Watch in Full HD with sound](https://cdn.jsdelivr.net/gh/trydavidqix/tide-compass@main/docs/video/trailer.mp4)** · 22 seconds · captured in the game

</div>

## The game

On his birthday, a boy from a fishing village finds a broken compass. The needle won't turn. It just keeps pointing out to sea.

*Tide Compass* (*Bússola das Marés* in Portuguese) is a third-person adventure made to look like a painting you can walk into. Talk to the villagers, learn to handle a boat, reach the lighthouse, and find out where that needle has been pointing all along.

<table>
<tr>
<td width="33%"><img src="docs/images/clip-sail.webp" alt="The boy sails a small wooden boat" width="100%"><br><b>Sail by the wind</b><br>Trim the sail, read the chart and follow the compass from island to island.</td>
<td width="33%"><img src="docs/images/clip-glide.webp" alt="The boy glides over a river" width="100%"><br><b>Go anywhere</b><br>Run, climb, glide, swim and dive. If you can see it, try to reach it.</td>
<td width="33%"><img src="docs/images/clip-fight.webp" alt="The boy strikes a mossy stone creature" width="100%"><br><b>Face giants</b><br>Read the move, find the opening. Foes vanish in smoke and light, never blood.</td>
</tr>
</table>

### Four islands, one sea

<table>
<tr>
<td width="50%"><img src="docs/images/island.webp" alt="The boy by a green lake" width="100%"><br><b>The home island</b>: a fishing village, fields, woods and a lake</td>
<td width="50%"><img src="docs/images/lighthouse.webp" alt="A lighthouse at night under the moon" width="100%"><br><b>The lighthouse island</b>: cliffs, reefs and a light in the dark</td>
</tr>
<tr>
<td><img src="docs/images/harbour.webp" alt="A sailing boat in a harbour town" width="100%"><br><b>The port city</b>: quays, market and old timber houses</td>
<td><img src="docs/images/dreams.webp" alt="A waterfall runs to a hidden beach" width="100%"><br><b>The island of dreams</b>: waterfalls, ruins and something older</td>
</tr>
</table>

### What's in it

- **A full story in 15 chapters**, from the first morning to the credits
- **Eight giant bosses**: three in the story and five optional challenges
- **A companion with a mind of his own**: Caju, the monkey, who you can also play as
- **Fishing, a tavern party and a notebook** to fill along the way
- **An original soundtrack** of 28 pieces
- **A calm mode** for players who want the journey without the pressure
- **Keyboard or controller**, from start to finish

<img src="docs/images/creature.webp" alt="The boy raises his sword in front of a huge stone turtle on the beach" width="100%">

## Play it

The game is in development and runs from the Godot editor. Its text is in Brazilian Portuguese for now.

You need [Godot 4.8](https://godotengine.org/download) (standard version) and about 3 GB of free space.

```sh
git clone --depth 1 https://github.com/trydavidqix/tide-compass.git
cd tide-compass
godot --import
godot res://menu/demo.tscn -- campanha=completa
```

The first launch takes a while, because Godot prepares the models.

<details>
<summary><b>Controls</b></summary>

| Action | Keyboard and mouse | Controller |
|---|---|---|
| Move | <kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> or arrows | Left stick |
| Camera | Mouse | Right stick |
| Jump | <kbd>Space</kbd> | A or ✕ |
| Run | <kbd>Shift</kbd> | B or ○ |
| Interact | <kbd>E</kbd> or <kbd>F</kbd> | X or □ |
| Attack | Left click or <kbd>E</kbd> | X or □ |
| Shield | Right click or <kbd>Q</kbd> | LB or L1 |
| Dash | <kbd>C</kbd> | RB or R1 |
| Change weapon | <kbd>Tab</kbd> | Y or △ |
| Center the camera | <kbd>R</kbd> | Press the right stick |

</details>

## Work with us

*Tide Compass* is a father-and-son project, built in the open, and it is looking for company.

| You are | What we can do together |
|---|---|
| **A publisher or platform** | Release, funding, porting and launch |
| **A studio or artist** | Animation, sound, voices and translation |
| **A tool maker** | Show your product at work in a real game |
| **A creator or journalist** | Early access, images and footage |

**[Start a conversation](https://github.com/trydavidqix/tide-compass/issues/new?template=partnership.yml)**. It is public, so please leave out anything confidential.

Want to build instead? The [contributing guide](CONTRIBUTING.md) has small tasks ready to pick up. And a ⭐ helps other people find the game.

## For developers

| Folder | What it holds |
|---|---|
| `world` | Islands, houses, interiors and props |
| `story` | Chapters and scenes. **Contains spoilers** |
| `combat` | Fights, bosses and their panels |
| `player` | The boy, camera, equipment, notebook and medallion |
| `characters` | Caju, the family, villagers and creatures |
| `sailing` | Boat, compass and chart |
| `wildlife` | Birds, wind, sky and time of day |
| `fishing`, `party` | Activities |
| `effects`, `art` | Ground, water, light and outline |
| `menu` | Menus, settings and saved games |
| `sounds`, `music` | Audio |
| `tests`, `tools` | Automated tests and code checks |

Folders, scripts, scenes and shaders have English names. Variables, comments and some model names are still in Portuguese.

Part of the code and art is made with AI assistance and reviewed by the author.

## License

The **code** written for this project is under the [MIT license](LICENSE). MIT does **not** cover:

- **Characters, story, dialogue, music, logo, images and video:** all rights reserved.
- **Models, textures and sounds:** each follows the license listed in the [credits](CREDITS.md). If none is listed, all rights reserved.

Found a security problem? See [SECURITY.md](SECURITY.md).
