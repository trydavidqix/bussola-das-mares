<div align="center">

<img src="docs/images/cover.webp" alt="The boy and the tamarin in the harbour village" width="100%">

# Tide Compass

**A 3D sailing adventure in third person. A boy and a golden lion tamarin leave their fishing village to follow an old compass.**

[![Tests](https://github.com/trydavidqix/tide-compass/actions/workflows/tests.yml/badge.svg)](https://github.com/trydavidqix/tide-compass/actions/workflows/tests.yml)
![Godot](https://img.shields.io/badge/Godot-4.8-478cbf)
![PC](https://img.shields.io/badge/PC-in%20development-1f8a83)

[Run it](#run-it) · [Controls](#controls) · [Contribute](CONTRIBUTING.md) · [License](#license) · [Credits](CREDITS.md)

</div>

> A father-and-son project in development, originally titled *Bússola das Marés*. There is no download yet: for now the game runs from the Godot editor, and its text is in Brazilian Portuguese.

## Teaser

<a href="https://cdn.jsdelivr.net/gh/trydavidqix/tide-compass@main/docs/video/teaser.mp4"><img src="docs/images/teaser.webp" alt="The boy and the tamarin climb a mossy mound, which wakes up as a giant stone creature, leaps after them and falls asleep again" width="100%"></a>

*Made with the game's own engine and characters. Select it to watch in Full HD, 17 seconds, no sound. The stone creature is not in the playable version yet.*

## What you can do so far

- Walk around the harbour village with the boy and the tamarin
- Climb, glide, swim and dive
- Catch five fish species and keep your records in a notebook
- Sail with wind, canvas and a nautical chart
- Visit the lighthouse island, the reef and the port city

<img src="docs/images/city.webp" alt="The port city" width="100%">

## Run it

You need [Godot 4.8](https://godotengine.org/download), the standard version without .NET.

```sh
git clone --depth 1 https://github.com/trydavidqix/tide-compass.git
```

1. Open Godot and choose **Import**.
2. Select `project.godot`.
3. Wait for the first import and press <kbd>F5</kbd>.

## Controls

| Action | Keyboard and mouse | Controller |
|---|---|---|
| Move | <kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> or arrows | Left stick |
| Run | <kbd>Shift</kbd> | B or ○ |
| Jump | <kbd>Space</kbd> | A or ✕ |
| Interact | <kbd>E</kbd> or <kbd>F</kbd> | X or □ |
| Camera | Mouse | Right stick |
| Center the camera | <kbd>R</kbd> | Press the right stick |
| Skip a scene | <kbd>Esc</kbd> | Start or Options |

## Contribute

There are small tasks in code, modelling, translation and accessibility, labelled [`good first issue`](https://github.com/trydavidqix/tide-compass/labels/good%20first%20issue). The [guide](CONTRIBUTING.md) explains how to pick one, run the tests and send your work.

**Want to help? Start here:**

- [Gameplay & input: camera sensitivity and inverted Y (#2)](https://github.com/trydavidqix/tide-compass/issues/2)
- [Accessibility: subtitle size and background (#5)](https://github.com/trydavidqix/tide-compass/issues/5)
- [3D art: fishing props (#9)](https://github.com/trydavidqix/tide-compass/issues/9)
- [Testing: one command to run every test (#13)](https://github.com/trydavidqix/tide-compass/issues/13)

You don't need to be an expert in every part of the game. A reproducible bug report, tested change, accessibility suggestion or small model with a compatible license is welcome.

If the project interests you, a star is a simple way to follow its progress. Feedback from people who actually try the game is even more valuable.

## Project layout

| Folder | What it holds |
|---|---|
| `player`, `companion`, `duo` | Movement, camera, input and switching between the boy and the tamarin |
| `characters` | Character models, animation and faces |
| `world`, `wildlife`, `sky`, `art` | Village, islands, city, wildlife, time of day and shaders |
| `boat`, `sailing` | Wind, sail, chart and compass |
| `fishing`, `fish`, `party` | Fishing and the tavern party |
| `story`, `book`, `medallion`, `dad_workshop`, `house` | Story scenes and puzzles |
| `tests` | Automated tests and screenshot scripts |

Folders, scripts, scenes and shaders have English names. Variables, comments and some model file names are still in Portuguese.

Part of the code and art is made with AI assistance and reviewed by the author.

## License

The **code** written for this project is under the [MIT license](LICENSE).

MIT does **not** cover:

- **Characters, story, dialogue and game images:** all rights reserved.
- **Models, textures and sounds:** each follows the license listed in the [credits](CREDITS.md). If none is listed, all rights reserved.
