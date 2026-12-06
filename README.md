# Cassino After Hours

*Cards, ambition and forbidden knowledge in 1920s Cloverleaf.*

![An early Cassino fixture in the Copper Cellar, with the player's hand, table cards and two rivals visible](docs/screenshots/table.jpg)

Play your way from the Copper Cellar to the town championship in **The Open Seat**, a single-player campaign built around the traditional card game Cassino. Learn who runs the circuit, prepare for the next fixture at your apartment and see your title wins in print. **Quick Play** offers custom matches and three tournament formats.

## Install and play on Linux

Clone the repository, run the installer and start the game. The installer uses Godot 4.7.2 stable or downloads the matching official engine for Linux x86-64 or ARM64. It installs a launcher in your user account.

```sh
git clone https://github.com/kingbonj/cassino-after-hours.git
cd cassino-after-hours
./install.sh
~/.local/bin/cassino-after-hours
```

For ZIP downloads, the Godot Editor, updates, or a standalone Linux export, see the [installation and build guide](docs/install.md).

## What you can play

- **The Open Seat** takes you through fourteen venues, from underground clubs to the Host’s Room. Win qualifiers and title matches to earn trophies, cards, equipment and access to new rooms.
- **Prepare between matches.** Set up your deck, outfit and keepsake, spend your credits at the bar or lockbox shop, and recover membership money in exhibitions.
- **Explore Cloverleaf after hours.** Attend festivals, solve Cassino puzzles, read the Harbour Gazette, or cast a line at Sunset Pier.
- **Quick Play** gives you Classic, Royal and other Cassino variants with adjustable opponents, match length, furniture and felt. Quick Tournament offers Standard, Knock-out and Championship formats.
- **Local profiles** keep discoveries, unlocks and achievements across careers. Three career slots leave room to try a different deck or approach.

[Player guide and scoring reference](docs/playing.md)

## Screenshots

| The Open Seat | Between matches |
| --- | --- |
| ![Nell greets the player at the Copper Cellar](docs/screenshots/copper-cellar.jpg) | ![The player's apartment with its campaign and collection controls](docs/screenshots/apartment.jpg) |
| ![A festival Cassino fixture at the Salt Meadow Big Top](docs/screenshots/festival.jpg) | ![The Harbour Gazette reports the Copper Cellar title result](docs/screenshots/gazette.jpg) |

[Full screenshot gallery](docs/screenshots.md)

## Repository

The game project is in [`godot/`](godot/). Open [`godot/project.godot`](godot/project.godot) in the Godot project manager to work on the source. The repository includes the scenes, scripts, UI shaders, campaign data, artwork, sound and Linux export preset.

[Project layout, runtime data and credits](docs/project.md)
