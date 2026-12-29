# Contributing

Thanks for your interest in Tide Compass.

## Getting started

1. Pick a task labelled [`good first issue`](https://github.com/trydavidqix/tide-compass/labels/good%20first%20issue) or [`help wanted`](https://github.com/trydavidqix/tide-compass/labels/help%20wanted) and comment on it, so two people don't do the same work.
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

To reproduce the CI test command on Linux, use `--fixed-fps 60` and give each test a separate, fresh `XDG_DATA_HOME` (the workflow also limits each script to 280 seconds). Keep the import log and the output of each test. A zero exit code alone is not proof of success: inspect the output for `SCRIPT ERROR` and report any missing prerequisites.

`test_main_characters.gd` includes an identity comparison against original reference meshes. Those reference binaries (`menino.bin` and `mico.bin`) are not included in this repository. A maintainer who has the approved reference files can set `BUSSOLA_PROVA` to their directory and rerun the test. If the variable is unset, the test reports `SKIP IDENTITY` for each unavailable comparison. If it is set but a reference cannot be opened, the test reports a failure. A skipped identity comparison remains unverified even if all other checks pass. Do not substitute the generated game meshes for the original references.

Headless tests do not verify GPU rendering, physical controllers or a native exported build. Report those separately when relevant. Do not include automatically generated `.godot/` or reimport changes in a test-only patch.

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
