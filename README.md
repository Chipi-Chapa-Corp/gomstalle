# Gömställe · Nocturne

One hunter stalks a party of four to six in a moonlit castle. Hiders win if anyone escapes. The hunter wins by catching everyone or keeping them inside until time runs out.

## Play

Keep the executable, `Gomstalle.pck` and Steam library together. Choose a costume and role, then **Play solo** for a round with bots. In **Multiplayer**, the host chooses the party size and can start with bots filling empty seats. For LAN, join using the host’s IP address. Steam lobbies require the Steam client.

- Move with **WASD**, sprint with **Shift**, jump with **Space** and hold **Tab** for the map.
- As a hider, hold **C** or **Ctrl** near cover. Press **F** in the air to slide.
- Collect wood with **E** and offer three at a ritual. Hold **F** to stir, tap **F** to turn pages, or time **F** as the star crosses gold. A second offering also completes the ritual. Finish all three and reach the gate.
- As the hunter, hold the right mouse button to aim and left-click to strike. Captured players can switch views with the arrow keys.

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
