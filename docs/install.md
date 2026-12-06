# Install and build

## Play the Linux release

[Download the standalone ZIP](https://github.com/kingbonj/cassino-after-hours/releases/latest/download/Cassino-After-Hours-Linux-x86_64.zip) on Linux x86-64. Extract it to a folder you can write to and run **Cassino-After-Hours.x86_64**. To launch from a terminal in that folder, use these commands. The first restores executable permission if your ZIP extractor dropped it.

```sh
chmod +x Cassino-After-Hours.x86_64
./Cassino-After-Hours.x86_64
```

The executable includes Godot and the game data. The ZIP also contains the README, licence, credits and the complete plain-text walkthrough at `docs/walkthrough.txt`. For a checksum, see the [release page](https://github.com/kingbonj/cassino-after-hours/releases). To update, extract the new release into a separate folder. The game keeps your saves in the same [user data directory](#saves-and-troubleshooting).

## Linux installer for the source checkout

The installer uses Godot **4.7.2 stable**. It can reuse a matching `godot4` or `godot` on your path, or you can set `GODOT_BIN` to a specific executable. Automatic downloads support Linux x86-64 and ARM64 and use `curl`, `unzip` and `sha256sum`. The download comes from the Godot release and is checked against its pinned SHA-256 digest.

```sh
git clone https://github.com/kingbonj/cassino-after-hours.git
cd cassino-after-hours
./install.sh
~/.local/bin/cassino-after-hours
```

You can also download and extract the repository ZIP, open a terminal in the extracted folder and run `bash install.sh`. Keep the extracted folder because the launcher reads the game source there. The first asset import can take a few minutes. Allow room for the source, Godot and its local import cache.

The installer writes the launcher to `~/.local/bin/cassino-after-hours`. Set `CASSINO_BIN_DIR` to choose another directory. A downloaded engine is cached in `${XDG_CACHE_HOME:-$HOME/.cache}/cassino-after-hours/`. The launcher accepts Godot’s command-line arguments, such as `--windowed`.

After pulling an update or moving the checkout, rerun the installer from the new location. To remove the launcher, delete it from the directory where it was installed. You can then remove the checkout and its engine cache independently of your save files.

[Godot 4.7.2 stable download](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable)

## Run from the Godot Editor

Open the Godot project manager, import `godot/project.godot`, let the editor finish importing the assets and press **F5**. The project uses the Compatibility renderer. This route also lets you try the project on other systems supported by the editor. The checked-in standalone export preset is for Linux x86-64.

With the matching editor installed, run these commands from the repository root.

```sh
godot --headless --path godot --editor --import --quit
godot --path godot
```

## Export a self-contained Linux build

Install the matching export templates through **Editor → Manage Export Templates**. In the editor, use **Project → Export → Linux**. You can also run the export from the repository root.

```sh
mkdir -p build
godot --headless --path godot --editor --import --quit
godot --headless --path godot --export-release Linux "$PWD/build/Cassino-After-Hours.x86_64"
./build/Cassino-After-Hours.x86_64
```

The executable contains the game pack. The build directory and the editor’s import cache are ignored by Git.

## Saves and troubleshooting

- On Linux, the default save directory is `~/.local/share/godot/app_userdata/Cassino After Hours/`. With `XDG_DATA_HOME` set, the game uses its `godot/app_userdata/Cassino After Hours/` subdirectory. Close the game before copying that folder as a backup.
- If your shell cannot find the launcher, run `~/.local/bin/cassino-after-hours` directly or add the launcher directory to your path.
- If the installer reports missing tools, install the named utility using your distribution’s package manager and run it again.
- If an import is interrupted, rerun the installer from the project folder. If export reports missing templates, install the templates that match the running editor version.
