# 3D Arena Battle

A beginner-friendly Godot 4 prototype for Android. The arena uses fictional glowing energy orbs rather than realistic weapons.

## Current prototype
- 3D arena and third-person player
- Touch-screen buttons and keyboard movement
- Energy-orb target practice
- Early local Wi-Fi host/join networking using ENet on port 2456

## Wi-Fi play
Both phones must be connected to the same Wi-Fi network. One player taps **HOST**. The other enters the host phone's local IP address and taps **JOIN**. Router/client isolation or phone firewall settings can prevent local connections. This networking code is an early prototype and needs testing on real devices before multiplayer is considered complete.

## Run in Godot
1. Install Godot 4.3 or later.
2. Import this repository's `project.godot`.
3. Open `main.tscn` and press Play.

## Android APK
No APK has been built or attached yet. Export requires Godot Android export templates and the Android SDK. A successful Android build workflow will be needed to publish an installable APK.

## Important
This is a starter prototype, not a finished game. Test touch controls, Wi-Fi connectivity, and performance on real Android devices.
