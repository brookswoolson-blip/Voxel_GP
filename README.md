# Voxel Grand Prix

A voxel racing game with sixteen circuits, thirty-three cars, weather, damage and three ways of
handling.

## Play the Godot version

1. Install [Godot 4.8](https://godotengine.org/download) (the standard version, not .NET).
2. In Godot's project list, choose **Import** and open `godot/project.godot`. The first import takes
   a minute.
3. Press **F5**.

To make a program you can share, use **Project > Export**. Windows on
Intel and AMD (`Windows`), Windows on ARM (`Windows ARM64`), Linux and macOS are set up.

The original browser version still works: open `Voxel Grand Prix.html`.

## Work on it

The rules for the code are in [CLAUDE.md](CLAUDE.md).

| Task | Command |
| --- | --- |
| Check the style | `tools/style/run_style.sh` |
| Check and reformat | `tools/style/run_style.sh --fix` |
| Run every test | `GODOT=/path/to/godot tools/run_tests.sh` |
| Check the style before every commit | `git config core.hooksPath .githooks` |

The style check needs Python 3 and installs gdtoolkit by itself the first time. On Windows, run these
in Git Bash.

## Des Moines buildings

The high-rises of the Des Moines circuit are made from SimCity 4 models and stand by their real
latitude and longitude (`godot/data/scenery/dsm_places.json`). Positions © OpenStreetMap contributors,
available under the [Open Database License](https://www.openstreetmap.org/copyright).
