# Gömställe

An asymmetric hide-and-seek game of nimble gnomes and royal knights in a painterly moonlit castle bazaar.

Built with Godot 4.5.1 and GodotSteam (`SteamMultiplayerPeer` + local dev LAN mode).

## Gameplay

- **Two phases**: Gnomes awaken **3 of 4 Sunstones** across the multi-level castle bazaar (cellar, market plaza, banquet hall, apothecary, forge, and battlements) while dodging **1–2 Knights**. Awakening 3 Sunstones lights the plaza festoon garlands and rolls open the carved **Sun Door** at the Forest Burrow for a 45-second endgame escape to golden dawn.
- **Statue Freeze (`C`)**: Gnomes can freeze into glazed clay garden gnome statues among the bazaar's real ceramic decoys. Nerves drain while a Knight is close (triggering a loud sneeze if held too long); a Knight who swings at a real clay statue shatters it and is stunned.
- **Capture, Rescue & Self-Lockpick**: Caught gnomes ride in the Knight's sack to the Cellar Pen. Captives can wriggle free (`F`), be untied from behind (`E`), be rescued at the Pen (`E`), or pick the Pen lock from inside (`E`) while Knights are away. On a 3rd capture, a gnome becomes a glowing Spirit Wisp that scouts for teammates.
- **20 Perks & 4 Knight Archetypes**: Royal Knight, Old Moss, Crag Howler, and Bog Leaper, plus 10 Gnome perks and 10 Knight perks selectable in the lobby.
- **5 Side NPCs**: Mouse King (cellar tunnels + faster Pen unlock), Owl Sentinel (spots sprinting gnomes), Forest Witch (mushroom mist + brew/catalyst/smoke), Goblin Peddler (gadgets & intel), and Wizard King Ghost (mid-match global aura buff).

## Running & Testing

- Start the game via `third_party/godotsteam/godotsteam --path .` (or `--dev --host` for local dev lobby).
- Run the GUT test suite:

```bash
USE_STEAMGODOT=0 GODOT_BIN="$PWD/third_party/godotsteam/godotsteam" GODOT_HEADLESS=1 ./scripts/run_tests.sh
```
