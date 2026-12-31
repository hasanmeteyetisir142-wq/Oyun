# NOVARA — Pre-Alpha 0.2

A stylized hybrid open-world multiplayer PC prototype with rolling terrain, village, forest, lake, glowing crystals and voxel-style building.

## Play
Download the Windows build from the Actions tab:
1. Open the latest successful "Build NOVARA for Windows" workflow run.
2. Download the NOVARA-Windows-x64 artifact.
3. Extract the ZIP and run NOVARA.exe.

No local Godot installation or editor steps are required.

## Controls
- WASD: move
- Space: jump
- Mouse: look
- Left click: place a block
- Right click: remove a placed block
- Middle click: capture mouse
- Escape: release mouse

## Multiplayer prototype
One player selects "Yeni dünya oluştur". Other players enter the host's reachable IP and select "Arkadaşının dünyasına katıl". The game uses ENet UDP port 2456. LAN testing is supported; internet play may require router port forwarding or a hosted dedicated server. This is not yet matchmaking.

GitHub Actions downloads Godot 4.3 and exports the Windows x64 executable automatically on each push to main.
