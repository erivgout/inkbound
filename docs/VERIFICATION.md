# Verification — 2026-09-18

Engine: Godot 4.7.2 stable, GDScript, Compatibility renderer.

## Automated

- `tests/test_runner.gd`: **406 checks passed**. Covers all 80 unit variants, upgrade caps, purchases, equipment bonuses, save round trips and backup recovery, corrupt schema rejection, deployment after reloading, mana and cooldown rules, air-targeting restrictions, all 20 spells, all six heroes, each mode's objective, rewards, experience, star persistence, population limits, and chapter boss deployment.
- Starter-army campaign simulation: **victory in 43.5 simulated seconds**, nine enemies defeated, keep health 1,400/1,400. Uses the initial roster, hero, ballista, and income upgrades, without permanent purchases.
- `tests/ui_smoke.gd`: **passed**. All screens, every armory page, all five modes, pause/resume, result overlays, and two simultaneous injected finger inputs with release and mouse-emulation filtering. Saves isolated from player progress.
- `tests/capture_screens.gd`: desktop OpenGL rendering of home, campaign, army, heroes, battle, and hero mission screens; images inspected during development.

## Android

- Android debug export built with matching templates, Java 17, and Android SDK build-tools 36.0.0.
- APK contains ARM64 and ARMv7 native libraries; minimum SDK 24, target SDK 36.
- Manifest requests vibration permission; no Internet permission.
- APK installed and launched successfully on the connected **Samsung SM-S928U**. Actual device rendering used OpenGL ES 3.2 on Adreno 750. Home screen rendered correctly in landscape with aspect-preserving side margins.
- Device log inspected after launch: no Godot script errors or Android runtime exception.
- Further automated device input was stopped when another app came to the foreground. Full physical-device battle play, true concurrent finger gestures, audio/vibration perception, thermal behavior, and long-session performance have **not** been validated. Injected touch tests run locally, not on the physical device.

## Practical limits

This is a playable independent first version. Automated checks verify mechanics; they do not establish complete campaign balance or exact parity with Cartoon Wars 2. There is no online leaderboard, store publishing configuration, battle checkpoint serialization, or original-game content. Larger Android device coverage and long-term balance remain follow-up work.
