# Voxel Grand Prix

The game is the Godot 4.8 project in `godot/`. `Voxel Grand Prix.html` is the original browser
game. It is the reference for how things should look, drive and sound; don't edit it.

## Rules for the GDScript in `godot/`

These are hard rules. A hook checks them when you finish, using gdtoolkit (`gdformat` and `gdlint`)
and `tools/style/guide_rules.py`, and you can't finish until they are met.

1. **Style guide.** Follow the official GDScript style guide, including its order of code: signals,
   enums, constants, static variables, exports, variables, `@onready`; then static functions, `_init`,
   `_enter_tree`, `_ready`, `_process`, `_physics_process`, other virtual functions, public
   functions, private functions, inner classes. Lines have at most 100 characters.
2. **Types.** Every variable, loop variable, parameter and return value states its type. Use
   `:=` only where the line itself shows the type, such as `var box := BoxMesh.new()`.
3. **Libraries, not models.** Use GDScript, the engine and normal libraries. Never call OpenAI,
   Claude or any other language model from the game for something a library can do.
4. **Small pieces.** One job per script, functions of at most 35 lines, a `##` comment at the top of
   every script and above every function.
5. **Tests.** Every `scripts/**/name.gd` has a `tests/unit/test_name.gd` with tests of what it does and
   at least one `test_performance_*`.
6. **Working first, then fast.** Get a feature working correctly before optimising it, and measure
   before and after.
7. **Data in files.** Tracks, cars, colours and tuning are JSON in `data/`; models, pictures, music and
   sounds are files in `assets/`. Don't put such data in scripts.

## Commands

- Style: `tools/style/run_style.sh` checks, `tools/style/run_style.sh --fix` also reformats.
- Tests: `tools/run_tests.sh` runs all, `tools/run_tests.sh lap_timer` only `test_lap_timer.gd`.
  Set `GODOT` to the Godot 4.8 program if it isn't on the path as `godot`.

## Where things are

- `scripts/core` settings, input, units; `track` circuits and surfaces; `physics` driving;
  `drivers` CPU drivers; `race` rules, laps, weather; `cars` specs, voxel meshes, dents; `world`
  scenery; `view` camera and effects; `audio`; `ui` menu, race display, cockpit; `main` start here.
- The simulation (`track`, `physics`, `drivers`, `race`) knows nothing about nodes. `RaceSession` runs a
  race; `RaceScreen` passes its state to the pictures, the display and the sound.
- World directions: x is east, y is up, z is south. A `Vector2` on the map is (east, south).
- `tests/reference/` holds figures recorded from the original game, which the tests compare with.
- `tools/legacy_export/` took the data and sounds out of the original page. It isn't needed to play.
- `tools/des_moines/` turns SimCity 4 building models into `godot/assets/buildings/` (`convert.py`), finds
  where they stand from OpenStreetMap (`place.py`) and checks that they can be seen (`sightings.gd`).
  `land.py` takes the land's true heights from a SimCity 4 region and `town.py` the streets, river and
  plain buildings from OpenStreetMap. The layout of that circuit is metres east and north of one place.
  It isn't needed to play. Run it on a copy of the Plugins folder.
- `tools/adverts/convert.py` turns the made-up sponsors of Brooks's Demo Derby game into voxel pictures in
  `godot/assets/adverts/`. It only reads them; run it on a copy of that project. Which signs a circuit
  gets, and their size and spacing, is in `godot/data/scenery/adverts.json`.
- The game draws with Godot's Mobile renderer, through Direct3D 12 on Windows, because Brooks's Adreno graphics
  has no OpenGL driver of its own. Where that isn't available Godot falls back to the Compatibility renderer.
  `shaders/colour.gdshaderinc` and `scripts/world/light_balance.gd` make both look the same. On a machine without
  a graphics card the Mobile renderer shows no sun; check pictures with `--rendering-method forward_plus`.
