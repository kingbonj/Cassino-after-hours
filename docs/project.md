# Project layout

Open `godot/project.godot` with Godot 4.7.2 stable. The public source runs the same campaign, local profiles and Quick Play modes as the Linux export.

| Location | Contents |
| --- | --- |
| `godot/scenes/front.tscn` | Title screen, campaign and Quick Play menus, apartment and other front-end views |
| `godot/scenes/table.tscn` | Cassino table, match controls and results |
| `godot/scripts/` | Rules, opponents, career progression, profiles, display and audio |
| `godot/data/` | Fixtures, dialogue, cards, venues, festivals, puzzles, items and audio credits |
| `godot/assets/` | Decks, rooms, portraits, illustrations, typefaces, sound and Godot import settings |
| `godot/shaders/` | Card, table, weather and lighting effects |
| `docs/` | Installation instructions, player guide, plain-text walkthrough and screenshots |

The table uses `rules.gd` for legal moves and Cassino scoring. `ladder.gd` and `ladder.json` define campaign fixtures, purses, memberships and lockboxes. `ladder_story.gd` and `open_seat.json` load the campaign dialogue. Lower the risk of breaking a save by keeping established IDs for venues, decks, outfits, keepsakes and awards.

The engine reads some generated artwork through `assets/generated/atlas.json`, `data/avatar_art.json` and `data/standing_art.json`. Keep the sheet paths and region coordinates together when moving or replacing artwork. Commit Godot `.uid` and `.import` sidecars alongside their source files.

The [build guide](install.md#export-a-self-contained-linux-build) covers clean import and export. After changing a visual or audio asset, launch the relevant venue, deck, campaign screen or Quick Play option from the exported game as well as the editor. This checks resources the game loads by name at runtime.

## Credits and third-party notices

The original software is available under the GNU GPL, version 3 or later. Read the [licence](../LICENSE) and [project notice](../NOTICE.md) for the scope and third-party terms. The engine, typeface and sample-library notices are included under `godot/assets/`. The full music and sound attribution catalogue is in [`godot/data/audio_credits.json`](../godot/data/audio_credits.json). In-game credits are available through **Settings → Audio → Audio Credits**. The engine and font licences can be opened from there.
