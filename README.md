# Godot AI Bridge

An experimental bridge between ChatGPT, this GitHub repository, and the Godot 4 Android editor.

## How it works

1. ChatGPT prepares project files and commits them to this repository.
2. The Godot editor plugin reads `bridge_manifest.json`.
3. The plugin downloads only the listed files into the open Godot project when you press **Check and apply updates**.

This is a pull-based prototype, not a live remote-control connection. Godot does not receive changes while the editor is closed, and the first plugin installation is manual.

## Install the plugin

1. Download this repository as a ZIP from GitHub.
2. Extract the `addons/godot_ai_bridge` folder into the root of your Godot project, so the path becomes `res://addons/godot_ai_bridge/plugin.cfg`.
3. In Godot, open **Project > Project Settings > Plugins** and enable **Godot AI Bridge**.
4. Open the **AI Bridge** dock.
5. Enter repository `hashirohamada-debug/godot-ai-bridge.`, branch `main`, and a GitHub fine-grained personal access token with **Contents: Read-only** permission for this repository.
6. Press **Check and apply updates**.

The token is entered only in the plugin UI. Do not send it to ChatGPT or commit it to the repository. Treat it like a password.

## Manifest format

Only files explicitly listed in `bridge_manifest.json` are eligible for download:

```json
{
  "version": 1,
  "files": [
    { "path": "scripts/player.gd" },
    { "path": "scenes/player.tscn" }
  ]
}
```

The prototype rejects absolute paths, parent-directory traversal, `project.godot`, its own plugin folder, and the generated `.godot` directory.

## Safety and limitations

- Back up the Godot project before applying updates.
- Test first in a disposable project.
- This is an early prototype and has not yet been tested on your exact Godot Android build.
- It currently downloads files on demand; background polling and a preview/diff screen are not implemented.
- It does not execute shell commands or modify files outside the open Godot project.
- The repository is private, so the plugin needs a read-only GitHub token to download files.

## Roadmap

- Preview diffs before applying.
- Automatic update checks.
- Per-file approve/ignore controls.
- Better error handling and compatibility tests across Godot 4 Android versions.
