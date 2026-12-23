# Tetris and Sand

A small Godot 4 mobile-friendly puzzle game prototype.

## Modes
- **Classic:** standard falling tetrominoes, line clearing and score.
- **Sand Mode:** locked pieces become individual sand grains that fall and slide.
- **2 Player Turn Battle:** local hot-seat play. Players alternate turns; clearing lines sends garbage rows to the other player's board.

## Controls
- Keyboard: Left/Right or A/D to move, Up/W to rotate, Down/S to soft drop, Space to hard drop, Escape for menu.
- Touch: on-screen LEFT, RIGHT, ROTATE and DROP buttons.

## Run
Open this folder in Godot 4.3 or newer and press Play.

## Android export
In Godot, install the Android export templates and configure an Android SDK/JDK. Then use Project > Export > Android to create the APK. The project uses the Compatibility renderer for broad device support.

This is an early playable prototype. Multiplayer is local turn-based on one device; online multiplayer and spectator networking are not implemented yet.
