# Cassino After Hours

*Cards, ambition and forbidden knowledge in 1920s Cloverleaf.*

![Cassino After Hours title screen overlooking a rain-soaked harbour](docs/screenshots/title.jpg)

**Cassino After Hours** is a single-player card game set in a fictional harbour town in 1927. Its campaign, **The Open Seat**, follows your climb through Cloverleaf’s Cassino championship. You start at a cellar table with six credits and an invitation from Nell. As the Gazette starts printing your name, people you meet on the circuit let slip pieces of a story about an earlier championship. By the time you reach the Host’s Room, you’ll have more than the trophy to think about.

**14 venues · 66 circuit and festival opponents · 11 campaign decks · 459 collectible items · 9 festivals · 51 puzzles**

[Install](#install-and-play) · [Why I made it](#why-i-made-it) · [Campaign](#the-open-seat) · [Decks and collection](#decks-and-collection) · [Modes and variants](#play-modes) · [Screenshots](#screenshots) · [Credits](#credits) · [Licence and redistribution](#licence-and-third-party-material) · [Plain-text walkthrough](docs/walkthrough.txt)

## Why I made it

### Why Cassino?

Because it’s a great card game. An eight can take another eight or a five and a three, and sometimes you can take all three in one play. The interesting bit is deciding what to leave on the table. Give away one easy capture and the cards you were saving for later might never pay off. I wanted a whole championship where a decision like that could cost you the cup.

Cassino, also spelled *Casino*, turns up in English print by 1792. It became popular in the United States in the nineteenth century, where players developed more variants. That variety is part of what makes it fun to put different house rules in different rooms. [Franco Pratesi’s history of Cassino](https://www.naibi.net/A/57-CASINO%20-Z.pdf#page=3) · [Pagat’s rules and history](https://www.pagat.com/fishing/casino.html)

### Why fishing?

Cassino is a fishing game. You play a card from your hand to fish cards out of a shared pool on the table. Setting it in a harbour gave me an excuse to take that literally. At Sunset Pier you can put the cards away for a while, pick a bait and watch the float. Sometimes you bring back a fish for the Catch Book. Sometimes you bring back something you can use at the table. [Pagat’s guide to fishing card games](https://www.pagat.com/fishing/)

### Why is Cloverleaf so weird?

I love Lovecraft, RPGs, pixel art and old-school adventure games. I wanted the people and keepsakes I remember from RPGs, the rain and lamplight I love in pixel art, and the feeling an old adventure game gives you when a scrap of paper on a desk turns out to matter. That’s how I ended up with a town where the Gazette wants to know how you won your last hand and a stranger wants to know what came out of the prize case.

## Install and play

### Debian and Ubuntu x86-64

[Download the v0.2 Debian installer](https://github.com/kingbonj/Cassino-after-hours/releases/download/v0.2/cassino-after-hours_0.2-1_amd64.deb). Open a terminal in your download folder and run:

```sh
sudo apt install ./cassino-after-hours_0.2-1_amd64.deb
```

After installation, open your application menu and choose **Games → Cassino After Hours**. You can also search the menu for **Cassino After Hours**.

### Standalone Linux x86-64 ZIP

[Download the standalone ZIP](https://github.com/kingbonj/Cassino-after-hours/releases/latest/download/Cassino-After-Hours-Linux-x86_64.zip). Extract the whole archive, open the folder and run `Cassino-After-Hours.x86_64`. The game engine is included, so you can run it directly. The ZIP also includes the installation notes and the complete plain-text walkthrough. See [Releases](https://github.com/kingbonj/Cassino-after-hours/releases) for release notes and the checksum.

### Run from source

To run from source on Linux, clone the repository and use the installer. It uses Godot 4.7.2 stable and downloads the matching engine if needed on Linux x86-64 or ARM64. The first asset import can take a few minutes.

```sh
git clone https://github.com/kingbonj/Cassino-after-hours.git
cd Cassino-after-hours
./install.sh
~/.local/bin/cassino-after-hours
```

Keep the checkout where you installed it. The launcher reads the game files from that folder. You can also extract GitHub’s source archive and run `bash install.sh`, or open `godot/project.godot` in Godot and press **F5**. The build guide covers engine downloads, updates, save locations and standalone Linux exports. [Installation and build guide](docs/install.md)

## The Open Seat

Play your way through **14 venues and 40 required wins**, from the Copper Cellar and its working crowd to the private tables of the Host’s Room. Most venues have two qualifiers and a title match. After the Blue Note, the Asylum interrupts that pattern with a single heads-up Royal Cassino match against either Jeanette or Therese Voerman. Each offers a different title prize. The main fixture order is fixed, with optional festivals and story decisions along the way.

### What changes from table to table

- **A qualifier has two scores to beat.** At the Boiler Room, one qualifier rewards taking back your own builds and the next rewards taking a rival’s. You still need to win the Cassino count. At a public title table, the count itself decides the winner. A good loadout can make a particular capture worth much more towards a qualifier target, so think about the room you’re playing in when you prepare.
- **Rivals return in different roles.** There are 38 named opponents in the ranked circuit, and the festivals add 28 more. You can meet the same player at another venue or face a champion from an earlier room again at the final stop. The Host first seats you against Marcel Finch and Sylvia Crane, then Dorian Quill and Quinn. Beat both heats and the Host takes the opposite chair himself.
- **The Gazette reports the match you actually played.** After a title win, read the strongest hand, the plays worth writing about and the final breakdown. Early results start in the small-room column. Later in the season the paper follows your run. Between matches you can check post, tune the wireless, review your trophy cabinet or head to the pier.
- **The mystery follows the same circuit.** Nell’s brother disappeared after winning a previous championship. The people you meet remember different parts of that season, and winning a seat with the Host gives you the chance to hear what he knows. Decisions change which closing scenes you see, and an unusual collection can open a further table after the championship.
- **Music responds to scoring.** The game arranges the pit orchestra as you score. The Audio menu lets you audition eight arrangements alongside the period recordings used around town.

![Nell greets the player at the Copper Cellar](docs/screenshots/copper-cellar.jpg)

### Your first evening

1. **Create a profile and select New Campaign.** Pick a portrait and accent, then choose **Play Next Match** from the apartment.
2. **Read Fixture Details before sitting down.** Check the opponents, rules, prizes and membership fee. The Copper Cellar is free. Later venues charge a one-time membership that covers retries.
3. **Take your seat and watch both score displays.** In a qualifier, finish outright first in **Cassino Standing** and reach your **Campaign Target**. The target measures campaign scoring from captures, including relevant deck and equipment bonuses. Public title matches are decided by the Cassino count.
4. **Read Match Summary.** Open **Deal Stats** for the scoring breakdown. If you lose, you can reseat at the same fixture or return to the apartment and prepare again. Quitting a live match counts as a forfeit.
5. **Prepare for the next room.** Check your wallet before buying lockboxes or drinks. Hover over items in **Loadout** to see when their bonuses apply. If you need more credits, select **Earn Credits** to play an exhibition at the last venue whose title you won.

## Decks and collection

There are **11 illustrated campaign decks**. The Standard deck comes with a new career. Title prizes unlock most of the others, and one deck is hidden. Each has its own campaign trait. At a Quick Play table you can use the ordinary Classic pack or choose a campaign deck you’ve unlocked.

| Deck | Campaign trait |
| --- | --- |
| Standard | The first capture of a single loose card of the same rank pays a campaign bonus each deal. |
| Red | Every third capture adds a credit to the purse paid on a win, up to the purse limit. |
| Orange | Taking three or more table cards loads a bonus for your next capture. Trailing drops it. |
| Yellow | Leave one card, then sweep before a rival captures to earn a bonus. |
| Green | Once a deal you can trail during a capture streak and preserve it. |
| Blue | Your first build to be captured pays a bonus. You get more for taking it yourself. |
| Indigo | Alternate number cards and courts on successive captures to reveal a rival’s card. |
| Violet | Collect an ace and a two to earn a bonus, then start the pair again. |
| Black | Capture Big and Little Cassino in the same deal to earn a bonus. |
| White | Capture with a card of each suit to complete a scoring set. |
| Secret | Discover it through the campaign. Its unlock is explained in the walkthrough. |

There are **459 collectible items in the profile catalogue**, made up of **407 keepsake-category entries** and **52 wardrobe pieces**. The keepsake count includes festival prizes, fishing rods and story finds. Equip one deck, one outfit and one keepsake. After a title, you can add a special print, polish cards or use an earned transmutation before leaving the workshop.

The profile completion total is **637 entries**. It counts those items, **14 trophies**, **30 fish species**, **51 puzzles** and **83 achievements**. Four separate Table Records track exceptional Cassino scores. Your wallet and equipment belong to a career. Discoveries, achievements and unlocked decks are shared across the profile’s three regular save slots. **Profile Collection** shows totals and reveals individual discoveries as you earn them.

### Bars, lockboxes and the pier

The circuit offers **50 house drinks**. A bar menu shows each drink’s effect, price, serving delay and duration. Drinks can boost qualifier scoring when served, so timing the order can matter as much as choosing it. Some drinks also complete a themed set with your deck, outfit and keepsake. The Loadout tooltips explain what each matching piece adds. [Preparation and set bonuses](docs/playing.md#prepare-your-loadout)

Earn **lockboxes** from matches or fishing, or buy one in the apartment shop. Open it in **Collection**. The five tiers cost 14, 42, 110, 260 and 600 credits, from Standard through Legendary. Each has a two-in-three chance of paying its cash prize. The remaining chance gives a keepsake of at least the listed rarity, or possibly attire from Standard. Winning titles can award any tier.

At **Sunset Pier**, choose your water and bait, watch the float, and reel in when it dips. The Catch Book tracks species and best lengths. You can also land vouchers, keepsakes and lockboxes. The Fishing Shop sells six sets of attire and rods. Attire shortens the wait for bites, rods improve ordinary length rolls, and matching pieces improve your draw for rarer finds. After ten recorded catches at a tide, select **Next Tide** to keep fishing.

### Festivals and the Puzzle Book

The Gazette tells you when each of the **nine festivals** opens and which title closes it. Enter the competition, try its separate puzzle and collect venue-specific prizes. Formats include a three-round Draw Cassino bracket at the Blackwater Scenic Railway, a Diamond Cassino challenge at Frost Baths and a points-claim event at Cable House. Puzzles you miss at festivals become available in the apartment’s Puzzle Book after the festival closes.

The [plain-text walkthrough](docs/walkthrough.txt) is a 1990s-style FAQ with a full story guide, equipment recommendations for every act, a cast list, all 459 collectibles and a route to 637/637 profile completion. Ending and puzzle spoilers are marked. It includes one tested solution to each of the 51 puzzles.

## Learn Cassino

Cassino is about taking cards from a shared table. Select a card from your hand, then choose which cards or builds on the table to play against. Start with a guided hand under **How to Play** on the main menu.

| Play | Example |
| --- | --- |
| **Capture** | Play an eight to take another eight, a three and a five, or both groups together if the table allows it. |
| **Build** | Combine cards into a value you can take on a later turn. Keep the card that can capture the build in your hand, and remember that a rival can take it first. |
| **Trail** | Lay one card on the table for later play and pass the turn. |
| **Sweep** | Clear the entire table with a capture. It earns a point when the house uses sweep scoring. |

In Classic scoring, **most cards** earns 3 points and **most spades** earns 1. The **ten of diamonds** earns 2 as Big Cassino, the **two of spades** earns 1 as Little Cassino, and each **ace** earns 1. A tie for either majority awards no points for that majority. The last player to capture takes any cards left on the table. Royal Cassino gives jacks, queens and kings the values 11, 12 and 13, creating more ways to build and capture.

The house rules determine which plays and bonuses apply. Check **Match Details** at your table, or see the [player guide and scoring reference](docs/playing.md).

![A Copper Cellar qualifier showing the player’s hand, the felt and both score displays](docs/screenshots/table.jpg)

## Play modes

| Mode | How it plays |
| --- | --- |
| **The Open Seat** | A scripted campaign with qualifiers, title matches, venue fees, equipment and story decisions. Win all 14 titles to finish the circuit. |
| **Deck Challenges** | Replay the ranked circuit with one unlocked campaign deck. The deck is fixed and permanent upgrades are disabled. |
| **Quick Match** | Play a single match to a configurable point target against one to three AI opponents, subject to the ruleset. |
| **Quick Tournament · Standard** | Play 2–9 league matches with the same field. Earn standings points each match. Score margin separates players level on points. |
| **Quick Tournament · Knock-out** | Start at a four-player table. The lowest scorer goes out after each match. An extra deal resolves a tie for last place. The last two meet in the final. |
| **Quick Tournament · Championship** | Sixteen entrants start in four groups of four. You play three heads-up group fixtures. The top two from each group advance to the quarter-finals, then the semi-finals and final. Other fixtures are simulated and recorded in the bracket. |
| **How to Play and Puzzle Book** | Try guided hands or solve fixed positions with objectives such as a sweep, a protected card or a build you must reclaim. |

You can resume a Quick Tournament between fixtures. Set the number of deals or a point target for its matches. Standard leagues also support partnerships with four seats. Leaving a live Quick Match forfeits it, and leaving a live tournament fixture withdraws you from the tournament.

### Supported Cassino variants

| Preset | How the rules change |
| --- | --- |
| **Classic** | The 52-card game. Number cards take matches and sums. Courts normally take one court of the same rank. Most cards, most spades, aces and the two Cassinos score at deal end. |
| **Royal** | Courts capture and build at 11, 12 and 13. High aces, when enabled, can also play as 14. |
| **Twenty-one Point** | A race to 21 with live scoring and sweeps. You must claim victory. An early claim forfeits the game. |
| **Spade** | A race to 61 with live scoring. Each spade earns a point and the jack of spades earns two. The spade-majority bonus is replaced by these individual points. |
| **Diamond** | A 40-card deck with three-card hands, sweeps and no building in the preset. Most cards, most diamonds and the seven of diamonds score one point each. Taking all four aces, sixes or sevens scores two per set. The starting target is 11. |
| **Draw** | Heads-up Royal Cassino. After each play, draw one card until the stock runs out, then finish with the remaining cards in hand. |

Use **Advanced Settings → Customise Rules** for court rules, building, high aces, hand size, deal style, scoring and partnerships. You can also preview a venue with different furniture and felt, or let the venue rotate as a tournament follows the circuit. The four-seat Knock-out format uses batch dealing.

![Quick Tournament setup showing a Royal Cassino championship](docs/screenshots/quick-tournament.jpg)

## Controls, saves and accessibility

- **Mouse and keyboard.** Click or drag to select cards. Use **Esc** to go back, pause a table or skip eligible dialogue.
- **Controller.** Use the direction pad or left stick to move focus, the main face button to select, the shoulders to reach additional controls and the right stick to scroll. Prompts and bindings are under **Settings → Controls**.
- **Display and sound.** **Display & Reading** gives you window sizing, larger text, reduced motion and subtitle timing. **Audio** has separate volume and ambience options and lets you preview the scoring jazz arrangements.
- **Local saves.** Use the profile name on the main menu to switch profiles. Wallets, items and story choices belong to each career. Discoveries, achievements and deck unlocks stay with the profile when you retire a career. Delete a profile from the profile menu after confirming the warning. The installation guide lists the save folder for manual backups. [Save locations](docs/install.md#saves-and-troubleshooting)

## Screenshots

| Between matches | In print |
| --- | --- |
| ![The apartment with access to the next fixture, loadout and radio](docs/screenshots/apartment.jpg) | ![The Harbour Gazette reports a Copper Cellar title win](docs/screenshots/gazette.jpg) |
| **The Salt Meadow Big Top** | **The Fishing Shop** |
| ![A Cassino fixture inside the festival’s striped tent](docs/screenshots/festival.jpg) | ![Fishing outfits and rods arranged by rarity](docs/screenshots/fishing-shop.jpg) |

| The Lockbox Shop | Sunset Pier |
| --- | --- |
| ![The five lockbox rarities and their prices in the apartment shop](docs/screenshots/lockbox-shop.jpg) | ![Sunset Pier with water, bait and casting controls](docs/screenshots/sunset-pier.jpg) |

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

## Licence and third-party material

Cassino After Hours is a free, non-commercial release from its maintainers. The **GNU General Public License, version 3 or later, covers the original game code only**. Music, recordings, sound effects, artwork, fonts, dialogue and third-party characters or branding are outside that grant. Each work is subject to its own rights and terms. [GNU GPL](LICENSE) · [Rights, credits and project notice](NOTICE.md)

**Before you re-release or sell the game, clear the rights to everything you plan to ship.** Treat both the repository and the Linux ZIP as uncleared for third-party re-release or resale. Check each asset’s terms for your intended use, including any commercial use. Secure any missing permissions or remove or replace the affected material before distributing a build, even if you plan to give it away. Credits identify sources. Permission comes from the applicable licence or rights holder. [Rights, credits and project notice](NOTICE.md)

You are responsible for clearing rights and for any release or sale you make. To the extent permitted by law, I accept no responsibility for third-party redistribution, sales or resulting rights claims.

### What you can do with the code

- **Copy it or change it for yourself.** You can run the code, study it and make private changes. You can keep those changes private. [GNU GPL §2](https://www.gnu.org/licenses/gpl-3.0.html#section2)
- **Share it or sell it.** You can charge for copies of the original code or a modified version. Keep the copyright and licence notices, include the GPL text, and mark and date any distributed changes. The modified work based on the GPL code must stay under the GPL, and your recipients keep the right to modify and redistribute it, including for free. [GNU GPL §§4–5 and 10](LICENSE) · [GNU FAQ on selling copies](https://www.gnu.org/licenses/gpl-faq.en.html#DoesTheGPLAllowMoney)
- **Give people the source for the build you ship.** If you distribute a compiled build, provide the corresponding source as the GPL requires. For an online download, one way is to offer the exact source for that build alongside it at no extra charge. [GNU GPL §6](https://www.gnu.org/licenses/gpl-3.0.html#section6)

If you want to make a game to sell, I’d encourage you to make something of your own. Take what you enjoy about playing cards and give it your own setting, characters, art and music. Use AI if it helps you prototype or develop original material, and ship work you have the rights to use commercially. A game you distribute using this project’s GPL code still has to follow the GPL.
