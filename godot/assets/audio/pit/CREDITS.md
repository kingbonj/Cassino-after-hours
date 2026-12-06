# Cloverleaf pit orchestra

The game includes edited performances from the following CC0 1.0 sources. The CC0 dedication permits commercial distribution and adaptation. The instrument recordings were trimmed, resampled, seated in stereo, dynamically layered and arranged for the score display.

| Source | Recordings used | Licence |
| --- | --- | --- |
| Versilian Community Sample Library, Versilian Studios LLC | Snares, bass drum, cymbals, percussion, upright piano and tenor saxophone | [Publisher and CC0 notice](https://github.com/sgossner/VCSL/tree/c1ea7bcc3c7309650ab0da9d15c9cd1fbc4a4c7e) |
| VS Chamber Orchestra 2 Community Edition, Versilian Studios | Open and Harmon-muted trumpet, trombone, tuba, clarinet and pizzicato contrabass | [Publisher and CC0 notice](https://versilian-studios.com/vsco-community/) |
| Swirly Drums, Karoryfer Samples | Brush edge strokes and performed brush sweeps | [CC0 release](https://github.com/sfzinstruments/karoryfer.swirly-drums/tree/c40dafe0011cb2e54c0c220ff0fa308a11fc60f5) |
| Virtuosity Drums, Versilian Studios and Karoryfer Lecolds, performed by Austin McMahon | Mid microphone ride-bell strikes | [Publisher and CC0 notice](https://versilian-studios.com/virtuosity-drums/) |
| Weresax, Karoryfer Samples | Alto saxophone at two performed dynamics | [Pinned release](https://github.com/sfzinstruments/karoryfer.weresax/tree/a4d756b21d2a573aca0d840cce7e71ba5effd4c6) |
| Bear Sax, Karoryfer Samples | 1926 Conn baritone saxophone | [Pinned release](https://github.com/sfzinstruments/karoryfer.bear-sax/tree/7abb3c652525a15dfac80e1b5dfbba9964ee568f) |
| Ganjo, itsclipping | Six-string acoustic banjo, arranged in close four-note tenor voicings | [Pinned release](https://github.com/sfzinstruments/ganjo/tree/ccff5cd5cd3b513873a48994c07724d9d3c39e1c) |
| D. Smolken Double Bass | Acoustic bass body slaps | [Pinned release](https://github.com/sfzinstruments/dsmolken.double-bass/tree/c2985eb647109d2a8f30a70071e3e163339d7396) |

The cornet part uses an open trumpet recording with a rounded attack. The original concert-C gestures, swing rhythms, passing notes, bent attacks, drum rudiments and stereo seating are arrangements made for Cloverleaf. The recorded vibrato, snare rolls, cymbal crescendos, trombone falls and bass body strikes come from the players.

The source index in `tools/pit-orchestra/sources.json` identifies each input by upstream revision, file and Git blob hash. Rebuild with `python3 tools/pit-orchestra/bake.py --godot /path/to/godot`. The builder uses libsndfile and libsamplerate and writes the self-contained Godot resource. Audio plays offline. Original licence texts for the pinned libraries accompany this notice. [CC0 1.0 legal code](https://creativecommons.org/publicdomain/zero/1.0/legalcode.en)

## Optional preset recordings

The Default uses the original bank above. Optional presets add the following acoustic performances. Individual notes were cropped, filtered where necessary, retuned, arranged and seated in stereo. No complete phrase from a source recording is replayed.

| Instrument | Source and terms |
| --- | --- |
| Open cornet | Gottfried Ruben collection, Statsbiblioteket, [100,1 Tre melodier spillet på kornet](https://commons.wikimedia.org/wiki/File:100,1_Tre_melodier_spillet_p%C3%A5_kornet.flac), CC0. Excerpt provided by Jazz Crawl. |
| Muted and wah-muted cornet | Paloma.SSSS, [Womp Womp on Muted Cornet](https://freesound.org/people/Paloma.SSSS/sounds/841370/), CC0. Short and sustained cuts retain the player's recorded mute movement. |
| Bass saxophone | Adrian Rollini on the California Ramblers’ [Louisville](https://commons.wikimedia.org/wiki/File:%E2%80%9CLouisville%E2%80%9D_-_California_Ramblers_(1923).opus), Columbia A3979, 1923, historical US public-domain recording. Excerpt provided by Jazz Crawl. |
| Tenor banjo | Harry Reser on [Easy Goin’](https://archive.org/details/78_easy-goin_harry-reser-harry-reser_gbia3038004b), matrix 40092B, 1923, historical recording. George Blood / Great 78 Project transfer. The filtered notes retain some surface noise. |
| Soprano saxophone | Music Technology Group (MTG), with kinwie’s [MTG Solo Saxophones](https://github.com/sfzinstruments/MTG.SoloSax) edits, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). |
| Sustained tuba | VS Chamber Orchestra 2 Community Edition, as above, CC0. |

Run `python3 tools/pit-orchestra/bake_preset_instruments.py` with libsndfile installed to rebuild the optional WAVs from checksum-pinned sources. Godot imports these WAVs as 16-bit PCM for sample-accurate scheduling.


## Live ensemble notes

The optional bands also use `ensemble_notes.res`. It contains individual acoustic takes from the libraries and archive transfers above. The cornet bank includes exposed sustained notes from the same cylinder. The soprano bank includes MTG's performed piano and forte recordings. The stage positions, motifs, rhythms and ensemble voicings are original arrangements for Cloverleaf.

Rebuild with `python3 tools/pit-orchestra/bake_ensemble_notes.py --godot /path/to/godot`. The builder reuses the pinned source catalogue and the optional recording checksums. The written parts are in `godot/scripts/jazz_presets.gd`. The lab and the table use the same sampler and beat clock. The register-break study combines individual recorded notes and does not claim a library recording of the overblow transition.
