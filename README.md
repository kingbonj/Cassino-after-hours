# Cassino After Hours

*Cards, ambition and forbidden knowledge in 1920s Cloverleaf.*

![Cassino After Hours title screen overlooking a rain-soaked harbour](docs/screenshots/title.jpg)

**Cassino After Hours** is a single-player card game set in a fictional harbour town in 1927. Its campaign, **The Open Seat**, follows your climb through Cloverleaf’s Cassino championship. You start at a cellar table with six credits and an invitation from Nell. As the Gazette starts printing your name, people you meet on the circuit let slip pieces of a story about an earlier championship. By the time you reach the Host’s Room, you’ll have more than the trophy to think about.

[Install](#install-and-play) · [Campaign and features](#the-open-seat) · [Learn Cassino](#learn-cassino) · [Quick Play](#quick-play) · [Screenshots](#screenshots) · [Credits](#credits)

## Install and play

On Linux, clone the repository and run the installer. It uses Godot 4.7.2 stable and downloads the matching engine if needed on Linux x86-64 or ARM64. The first asset import can take a few minutes.

```sh
git clone https://github.com/kingbonj/cassino-after-hours.git
cd cassino-after-hours
./install.sh
~/.local/bin/cassino-after-hours
```

Keep the checkout where you installed it. The launcher reads the game files from that folder. You can also extract a ZIP and run `bash install.sh`, or open `godot/project.godot` in Godot and press **F5**. The build guide covers engine downloads, updates, save locations and standalone Linux exports. [Installation and build guide](docs/install.md)

## The Open Seat

Play your way through **14 venues**, from the Copper Cellar and its working crowd to the private tables of the Host’s Room. Most venues have two qualifiers and a title match. At the Asylum, the gallery cup is decided in a heads-up Royal Cassino match. The people you meet give each room its own rules, rivalries and conversations.

| Feature | What you can do |
| --- | --- |
| **The championship ladder** | Check your opponents and house rules, win qualifiers and title matches, and collect trophies and prizes. Use exhibitions to earn credits when a membership fee is out of reach. |
| **Decks and equipment** | Start with Standard and earn access to more of the game’s 11 decks. Equip one outfit and one keepsake, match equipment for set bonuses and apply permanent card upgrades after a title. |
| **Life between matches** | Use your apartment to prepare for the next table, read letters and the Harbour Gazette, listen to the wireless or look through your trophy cabinet. The Gazette records title results and carries notices for upcoming festivals. |
| **Bars and lockboxes** | Buy drinks with different effects and serving times. Spend credits on lockboxes or earn them through play and fishing. Open them for cash, keepsakes or attire. |
| **Festivals and puzzles** | Visit nine festivals with their own competitions and prizes. Solve a festival puzzle or work through 51 hands in the Puzzle Book, including puzzles you missed during the season. |
| **Sunset Pier** | Fish for your Catch Book, recover keepsakes and lockboxes, and pair fishing attire with a matching rod. |
| **Profiles and challenges** | Keep a local record of discoveries, achievements and unlocks across three career slots. Finish a regular career to open fixed-deck challenges for unlocked decks. |

![Nell greets the player at the Copper Cellar](docs/screenshots/copper-cellar.jpg)

### Your first evening

1. **Create a profile and select New Campaign.** Pick a portrait and accent, then choose **Play Next Match** from the apartment.
2. **Read Fixture Details before sitting down.** Check the opponents, rules, prizes and membership fee. The Copper Cellar is free. Later venues charge a one-time membership that covers retries.
3. **Take your seat and watch both score displays.** In a qualifier, finish outright first in **Cassino Standing** and reach your **Campaign Target**. The target measures campaign scoring from captures, including relevant deck and equipment bonuses. Public title matches are decided by the Cassino count.
4. **Read Match Summary.** Open **Deal Stats** for the scoring breakdown. If you lose, you can reseat at the same fixture or return to the apartment and prepare again. Quitting a live match counts as a forfeit.
5. **Prepare for the next room.** Check your wallet before buying lockboxes or drinks. Hover over items in **Loadout** to see when their bonuses apply. If you need more credits, select **Earn Credits** to play an exhibition at the last venue whose title you won.

## Learn Cassino

Cassino is about taking cards from a shared table. Select a card from your hand, then choose which cards or builds on the table to play against. Start with a guided hand under **How to Play** on the main menu.

| Play | Example |
| --- | --- |
| **Capture** | Play an eight to take another eight, a three and a five, or both groups together if the table allows it. |
| **Build** | Combine cards into a value you can take on a later turn. Keep the card that can capture the build in your hand, and remember that a rival can take it first. |
| **Trail** | Lay one card on the table for later play and pass the turn. |
| **Sweep** | Clear the entire table with a capture. It earns a point when the house uses sweep scoring. |

In Classic scoring, **most cards** earns 3 points and **most spades** earns 1. The **ten of diamonds** earns 2 as Big Cassino, the **two of spades** earns 1 as Little Cassino, and each **ace** earns 1. Watch the special cards as well as the size of your pile. Royal Cassino gives jacks, queens and kings the values 11, 12 and 13, creating more ways to build and capture.

The house rules determine which plays and bonuses apply. Check **Match Details** at your table, or see the [player guide and scoring reference](docs/playing.md).

![A Copper Cellar qualifier showing the player’s hand, the felt and both score displays](docs/screenshots/table.jpg)

## Quick Play

Choose **Quick Match** for one game or **Quick Tournament** for a series. The **Standard** tournament is a league, **Knock-out** starts with four players and eliminates one after each match, and **Championship** sends 16 players through groups and knock-outs. You can resume a tournament between fixtures.

Quick Play offers Classic, Royal, Twenty-one Point, Spade, Diamond and Draw Cassino presets. **Advanced Settings** lets you change match length, detailed rules, deck, drinks and the table appearance. Preview a venue with different furniture and felt, or let your tournament follow the circuit.

![Quick Tournament setup showing a Royal Cassino championship](docs/screenshots/quick-tournament.jpg)

## Controls, saves and accessibility

- **Mouse and keyboard.** Click or drag to select cards. Use **Esc** to go back, pause a table or skip eligible dialogue.
- **Controller.** Use the direction pad or left stick to move focus, the main face button to select, the shoulders to reach additional controls and the right stick to scroll. Prompts and bindings are under **Settings → Controls**.
- **Display and sound.** **Display & Reading** gives you window sizing, larger text, reduced motion and subtitle timing. **Audio** has separate volume and ambience options and lets you preview the scoring jazz arrangements.
- **Local saves.** Use the profile name on the main menu to switch profiles. Wallets, items and story choices belong to each career. Discoveries, achievements and deck unlocks stay with the profile when you retire a career. The installation guide lists the save folder for manual backups. [Save locations](docs/install.md#saves-and-troubleshooting)

## Screenshots

| Between matches | In print |
| --- | --- |
| ![The apartment with access to the next fixture, loadout and radio](docs/screenshots/apartment.jpg) | ![The Harbour Gazette reports a Copper Cellar title win](docs/screenshots/gazette.jpg) |
| **The Salt Meadow Big Top** | **The Fishing Shop** |
| ![A Cassino fixture inside the festival’s striped tent](docs/screenshots/festival.jpg) | ![Fishing outfits and rods arranged by rarity](docs/screenshots/fishing-shop.jpg) |

[Full screenshot gallery](docs/screenshots.md)

## Source and builds

The repository contains the playable **v0.2** Godot project, with game logic, dialogue, artwork, audio, shaders and the Linux x86-64 export preset. Start with [`godot/project.godot`](godot/project.godot). The project guide explains where to find Cassino rules, campaign data, table presentation and imported art. [Project layout](docs/project.md) · [Linux export instructions](docs/install.md#export-a-self-contained-linux-build)

## Credits

| Area | Credit and attribution |
| --- | --- |
| **Cassino After Hours** | Nebletech Industries. |
| **Engine** | Godot Engine and its contributors. [Godot copyright and licence notice](godot/assets/Godot-COPYRIGHT.txt) |
| **Period music** | Recordings include Paul Whiteman’s orchestra, the All Star Trio and the Original Dixieland Jazz Band, sourced through the Library of Congress National Jukebox. Sunset Pier features *Bossa Antigua* by Kevin MacLeod. [Track-by-track music and sound credits](godot/data/audio_credits.json) |
| **Scoring jazz** | The Cloverleaf pit orchestra uses recorded performances from the Versilian Community Sample Library, VS Chamber Orchestra 2 Community Edition, Karoryfer Samples and other credited libraries and archives. [Instrument sources and licences](godot/assets/audio/pit/CREDITS.md) |
| **Sound effects** | Card and chip foley includes work by Kenney. The scoring effects combine recordings from OpenGameArt, Freesound and other credited contributors. [Scoring sound credits](godot/assets/audio/foley/SCORING_CREDITS.md) |
| **Typography** | The project includes notices for Pixelify Sans and DejaVu. [Pixelify Sans](godot/assets/art/PixelifySans-OFL.txt) · [DejaVu](godot/assets/art/DejaVu-LICENSE.txt) |

In the game, open **Settings → Audio → Audio Credits** for music and recording attributions. The engine and font licences are available from the same screen.
