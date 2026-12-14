# Arena Zero

Godot 4 mobile FPS prototype. The complete project is in [`arena_zero/`](arena_zero/).

Open `arena_zero/project.godot` with Godot 4.7+ to play or export the Android project. Android export is configured in `arena_zero/export_presets.cfg`; install the matching Android build template and SDK in Godot Editor before exporting an APK.

Recent work includes map-specific arena palettes, upgraded AK-style rifle details, varied team uniforms, field-supply drops, headshot/kill-streak match rewards, optional Android gyroscope aiming, death-camera and round-transition animations, and a more forgiving default bot difficulty. Gyro can be enabled and tuned in the main menu. LAN play supports a host-versus-one-friend 1v1 match over the same Wi-Fi: select Host on one device, then join from the other using the host's local IPv4 address and UDP port 24567. The host is authoritative for hits and round scores.
