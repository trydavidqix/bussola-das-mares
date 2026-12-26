# Contributing

Thanks for your interest in Tide Compass.

## Getting started

1. Pick a task labelled [`good first issue`](https://github.com/trydavidqix/bussola-das-mares/labels/good%20first%20issue) or [`help wanted`](https://github.com/trydavidqix/bussola-das-mares/labels/help%20wanted) and comment on it, so two people don't do the same work.
2. Have another idea? Open an issue before you start.
3. Fork the repository, create a branch and change only what the task needs.
4. Run the game and the tests.
5. Open the pull request against `main`. For visual changes, add one image from before and one from after.

The [README](README.md#run-it) explains how to run the game.

## Tests

With Godot 4.8 on your path, from the repository root:

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/test_core.gd
```

Each `tests/test_*.gd` file covers one part of the game: `test_fishing.gd` is fishing, `test_village.gd` is the village, and so on. Run the one for the part you changed. GitHub runs all of them on your pull request.

## Code

- GDScript with explicit types.
- Use English for new names and comments. Older variables and comments are in Portuguese; you do not need to translate them.
- New features come with a test.
- AI tools are fine, as long as you understand, test and can explain what you send.

## Models and images

- Only your own work, or sources with a license that allows commercial use, such as CC0 or CC-BY.
- State the author, link and license in the pull request and add the source to [CREDITS.md](CREDITS.md).
- Nothing copied or extracted from other games.
- Models in GLB, in metres. Include the `.blend` file if you can.
- Style: large curved shapes, few details, painted colour.

## Not open for now

The author decides the story, new dialogue and the look of the main characters. Sound and mobile versions are not taking contributions yet.

## How changes reach the game

The author works on a separate copy and sends it here from time to time, so some commits are large. Work accepted here also goes into that copy, and your name stays in this repository's history.

## Licensing your work

Code is contributed under the [MIT license](LICENSE). Models and images are contributed under CC0 or CC-BY, your choice, stated in the pull request.

## Review

One person maintains the project, so a reply can take a few days. Small pull requests are reviewed faster. Mass submissions and pull requests unrelated to a task are closed.
