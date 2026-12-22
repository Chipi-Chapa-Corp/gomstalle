# Gömställe

A hide-and-seek game of small gnomes and one very large troll.

## Moonmarket

The game opens in a night market. Five gnomes feed the Sunlamp, one troll hunts them.

- Gnomes collect glowing seeds, carry up to three and pour them into the lamp in the plaza. Ten seeds light it.
- **Freeze** in the open to pass for one of the clay garden gnomes. Nerves run out while the troll is close. A troll that grabs a real statue is stunned.
- When the lamp is lit, roll a sun door open and get home. Three gnomes home before dawn win.
- A caught gnome rides in the sack until the troll reaches his cage. Friends can untie the sack or open the cage, and captives can pick the lock themselves while the troll is away.

Keyboard and gamepad prompts follow the device in use. **Controls** in the menu lists every key, **Settings** has graphics quality, larger text, a calm camera, mouse speed and sound.

Start **Solo with bots**, or **Host LAN** and have friends join by address. Run a test with `third_party/godotsteam/godotsteam --headless --path . --script res://scenes/dawn/night_test.gd`. To film a bot match, run `res://scripts/capture/round.gd` with a display and `--write-movie match.avi`.

## Bazaar

Open **Bazaar** from the main menu (or pass `--bazaar`). Gnomes charge three of four Sunstones in the moonlit bazaar and get 45 seconds to reach the forest burrow, while one or two Knights hunt them and deliver captives to the cellar pen.

- **WASD** move, **Shift** sprint, **Ctrl** crouch, **Space** jump / timed skill checks, **E** interact / charge Sunstones / deposit Sun Relics, **F** dash or Knight power, **Q** snare vine, **V** toggle Knight camera.
- Supports **Solo Practice** with bots and **Host / Join** multiplayer (Steam or local `--dev`).

## Run from source on Linux

This project uses Godot 4.5.1 with GodotSteam. From the repository root, run

```sh
git submodule update --init --recursive
./scripts/setup_godot_steam.sh
third_party/godotsteam/godotsteam --headless --import
third_party/godotsteam/godotsteam --dev
```

Append `--solo` to skip the menu. For local multiplayer, run one instance with `--dev --host` and a second with `--dev +connect_lobby 1`.

Run `./scripts/run_tests.sh` for the Godot suite, `python3 scripts/run_e2e_tests.py` for a host and client, or `python3 scripts/backtest_bots.py --seeds 1 2 3 4` for complete bot matches at each party size.

## Rebuild The Plan

With the editor above, a GPU display, FFmpeg and uv, run

```sh
uv run --python 3.12 --with-requirements scripts/trailer/nocturne/requirements.txt scripts/trailer/nocturne/film.py
```

The default cut is wordless. The first score render downloads the pinned instrument recordings. Use `--render clutch` to reshoot the escape and remix an existing cut.

Use `--dialogue` for English dialogue in the opening, ending with Bear’s shout. After a wordless render, `--dialogue --render table heist` reshoots the conversation and Bear’s chase while reusing the score, escape and title. The selected takes in `scripts/trailer/nocturne/takes` use original voices designed with [Qwen3-TTS VoiceDesign](https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign/tree/5ecdb67327fd37bb2e042aab12ff7391903235d3) and [Qwen3-TTS Base](https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-Base/tree/fd4b254389122332181a7c3db7f27e918eec64e3). Rebuilding the film needs no speech model or API key.
