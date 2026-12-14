# Gömställe · Nocturne

One hunter stalks a party of four to six in a moonlit castle. Hiders win if anyone escapes. The hunter wins by catching everyone or keeping them inside until time runs out.

## Play

Keep the executable, `Gomstalle.pck` and Steam library together. Choose a costume and role, then **Play solo** for a round with bots. In **Multiplayer**, the host chooses the party size and can start with bots filling empty seats. For LAN, join using the host’s IP address. Steam lobbies require the Steam client.

- Move with **WASD**, sprint with **Shift**, jump with **Space** and hold **Tab** for the map.
- Hold **C** or **Ctrl** to hide behind cover, or crouch while sprinting to slide. Jump toward low furniture to vault. **F** rolls on the ground and dashes in the air.
- Hold **E** at a glowing lamp to gather embers. Offer three with **E** at each ritual. Use the arrow keys to stir and reverse, repeat the book’s spells or catch the orrery’s alignments. You can also drag to stir. Complete all three rituals and reach the gate.
- As the hunter, hold the right mouse button to aim, left-click to strike and press **F** for your hunter’s power. Captured players can switch views with the arrow keys.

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
