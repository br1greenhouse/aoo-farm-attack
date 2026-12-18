# AOO Farm Attack for Age of Origins (Age of Z Origins) - automatic farm raids

**Stop tapping the same five buttons for an hour. Let your PC move your farm's resources to your main city while you do something else.**

An auto-attack script for **Age of Origins (AOO)**, whose full in-game title is **Age of Z Origins**: from a Windows PC with an Android phone plugged in over USB, it repeatedly sends your armies to attack one city (typically your own farm). It needs nothing else: it uses PowerShell (built into Windows) and `adb` (the script downloads it from Google if missing).

[**Download the latest release**](../../releases/latest) - unzip, double-click `Start-AOO-Farm-Attack.bat`, follow the on-screen steps.

## Why you may want it
- **Saves hours of tapping.** Raiding a farm is the same tap sequence every few seconds. The script does it for you, for as long as you want.
- **Uses all your armies.** With 1 to 5 armies out, it launches a new march as soon as troops are back, so none of them sit idle.
- **Nothing to install.** Windows 10/11 and an Android phone with a USB cable are enough. No Python, no root, no mods.
- **Safe by design.** First run is a single attack you can watch. Before every tap it checks that the game is on screen, it asks you to confirm where it will tap (red and green circles on a screenshot), and it stops by itself if anything unexpected shows up. You can stop it any time with `Q`.
- **Keeps everything awake.** Phone screen, the game's own screensaver and the PC stay on, so a long run is not interrupted.
- **Tuned for you.** Works on other phone sizes with a short guided calibration, and `config.txt` lets you nudge the tap points by a few pixels.
- **Two phones, two accounts.** Run one window per phone with `-Serial`.

## Quick start (3 steps)
1. Enable **USB debugging** on the phone and plug it in.
2. In the game, open the world map, go to the farm's X, Y so the city is centred, tap it > Attack, read the march time, then press Back.
3. Double-click `Start-AOO-Farm-Attack.bat`, press `Y` to accept the risks, answer the few questions (**use 1 attack the first time**) and confirm the two check screenshots.

Details, safety rules and troubleshooting are below.

## What this is, in the game (Age of Origins / AOO)
**Age of Z Origins** (a mobile zombie-apocalypse strategy game, Android package `com.camelgames.aoz`) lets players raid each other's cities: you send an army on a *march* to a city on the world map, it fights, and the winner loots part of the resources (food, oil, iron, rare earth) that the target has not protected. A common tactic is the **farm**: a second, low-level account of your own (or of a friend or alliance mate) that gathers and stores resources, and that your main account then attacks over and over to move the stock to the main city.

Doing this by hand is slow and repetitive. Each raid needs the same sequence of taps: tap the farm city on the map, wait for its menu, press **Attack**, pick the troops on the march screen, press **March**, then wait for the army to walk there, fight and come back before it can go again. With several armies you keep doing it every few seconds for a long time.

**This script automates exactly that loop on one fixed target city:**
1. taps the city, waits until its menu is really open, presses **Attack**;
2. on the troop screen unticks the three hero cards (they carry no loot and lose energy with repeated attacks) and presses **March**;
3. waits for the free armies to return, using the march time you give it, and repeats, using several armies in turn (1 to 5) so that new marches leave as soon as troops are free;
4. keeps the phone screen (and the game's own screensaver) and the PC awake for the whole run, and stops on its own if something unexpected is on screen.

**What it does NOT do:** it does not read the city's resources (it cannot know when the farm is empty), it does not move the map, heal troops, gather, join events or play the game in any other way, and it cannot loot what the target's warehouse protects. It works through the screen (adb taps and screenshots) and never touches the game's files, memory or network traffic.

**Typical use:** main account and farm on two accounts you own (or with the owner's agreement), the farm city centred on the map, the script left running while the armies shuttle back and forth. It has also been run on two phones at once (one window per phone, `-Serial`).

## DISCLAIMER - read before use
- **Unofficial tool.** Not made, endorsed or supported by the game's developers or publisher.
- **Account risk.** Automating a game may violate its Terms of Service and can lead to warnings, penalties or a ban. The risk is yours.
- **Wrong taps have real effects.** They can send troops to the wrong place, attack the wrong player, spend or lose resources, open other pages or even post a message in a chat. Use it only on your own accounts and against targets you are allowed to attack.
- **No warranty.** Provided "AS IS"; the author is not liable for any loss or damage.

The script shows this disclaimer at every start, in three screens (risks, safety rules, how to stop; press any key to go on), and requires you to press `Y` to continue.

## Safety rules
1. **First run: ONE attack only** (`Attacks = 1`, the default). Watch the phone and verify the army leaves toward the right city. Only then run long cycles.
2. **Do not move, drag or zoom the map while the script runs**, and do not use the phone. The script always taps the same fixed spots on the screen.
3. **Phone events can break the run:** pop-ups, notifications, incoming calls, alarms, low-battery warnings, update prompts. Turn on Do Not Disturb before starting. The script stops if the game is not in the foreground or the screen is not the map, but a pop-up appearing between two checks can still receive a stray tap.
4. Stay close during the first minutes, then check the phone from time to time.

## How to stop
- **Normal stop:** click the script window and press **Q**. It stops within a few seconds, after the action in progress.
- Or create an empty file named `STOP.txt` next to the script.
- **Emergency:** Ctrl+C, close the window, or unplug the USB cable. The game may be left on some page: check the phone.
- **After a call/pop-up interruption:** stop the script, dismiss the interruption, go back to the world map, redo the preparation (Go to X, Y; tap the city > Attack; Back), restart.

## Requirements
Short checklist (the script also shows it at every start):

| You need | Details |
|---|---|
| **A Windows PC** | Windows 10 or 11. Uses PowerShell 5.1, already included in Windows. Nothing to install. macOS and Linux are not supported. |
| **An Android phone** | With Age of Z Origins installed and logged in. Tuned on a 1080x2340 phone; other screens are scaled and may need the guided calibration or `config.txt` offsets. iPhones are not supported. |
| **USB debugging ON** | Settings > About phone > Software information > tap **Build number** 7 times to unlock Developer options; then Settings > Developer options > **USB debugging**. Menu names vary between brands. |
| **A data USB cable** | Plugged into the PC. Charge-only cables do not work. The first time the phone asks "Allow USB debugging?": check "Always allow" and confirm. |
| **adb** | Included in Google's platform-tools. If the script does not find it, it offers to download it from Google (about 7 MB, needs internet, only the first time). |
| **Phone ready** | Unlocked (a PIN/pattern lock screen cannot be handled), game open on the world map, portrait. The script keeps the screen on while it runs. Turn on Do Not Disturb. |
| **Map prepared by you** | In the game open the world map, coordinates bar > X, Y > Go (this puts the city at a fixed spot on the screen), tap the city > Attack and read the march time on the troop screen, then press the Back arrow to return to the map (do not press March). Do not drag the map afterwards. The script does not move the map. |

## How to use
0. Do the **prerequisite** above first (map with the city prepared, march time read, Back to the map).
1. Double-click `Start-AOO-Farm-Attack.bat`.
2. Read the disclaimer and press `Y`.
3. If this phone has never been used before: a **guided calibration** (about 3 minutes) may start. The script tells you what to tap on the phone and learns where the buttons are. It saves `profile-<width>x<height>.json`: friends with the same phone/resolution can reuse it. With a 1080x2340 screen (or the same proportions) it starts without calibration, using scaled values.
3b. The script then reminds you of the prerequisite and waits for you to press `Y`.
4. Questions: how many armies to keep out (1-5), march time in seconds (the time you read on the troop screen, e.g. 00:20), total attacks (**use 1 the first time**; 0 = no limit), maximum minutes (0 = no limit).
5. The script checks the taps in two steps: a screenshot with a RED circle (where it will tap the city) - press `Y` only if it is on the target city; then it taps the city once and shows a GREEN circle (where it will tap Attack) - press `Y` only if it is on the Attack button. Then it asks one last `Y` and starts. **All confirmations work the same way: press `Y` to say yes, any other key cancels.**

## What it does by itself
- **Screensaver / screen timeout (v1.2):** while waiting between attacks the script presses the Shift key (keyevent 59) at random intervals of 15-30 s. It has no effect on the game, but counts as input, so the game's screensaver and the phone's screen timeout do not start and stop the run.
- **PC kept awake (v1.2):** while the script runs it asks Windows not to sleep, not to start the screensaver and not to turn the display off (otherwise the script freezes until you unlock the PC). It is released when the script ends, also with Ctrl+C. It cannot stop a manual lock (Win+L) or a lock forced by company policy.
- **Waits for the city menu (v1.2):** after tapping the city the script checks that the menu has really appeared before tapping Attack, so a late menu no longer makes it tap a neighbouring building. If the menu does not appear it retries, and stops after 4 failures in a row. The log shows "city menu took about X s" when it is slow.
- **Heroes unticked (v1.1):** on every troop screen, before March, the script unticks the three cards at the top (Titan, Empress, aircraft): they carry nothing and get tired (lose energy) after repeated attacks. It verifies the ticks on a screenshot; if it cannot untick them it does NOT march and stops.
- **Automatic interval:** starts at `(2 x march + 4) / armies` seconds. If there are no free troops it lengthens it; after 15 successful launches it shortens it.
- **Safety checks:** before every tap it checks that the game is in the foreground; after every attack it checks the screen. On an unexpected page it goes back and **stops** (it cannot know if the map is still on the city): fix it and restart. The screen is kept on from the start and your own setting is restored at exit; if the screen is off it wakes it, and it only swipes if a lock screen is showing (a swipe on the map would drag it).
- **Slightly different taps:** position and pauses vary at every tap.
- **Input validation:** invalid values (text, negative numbers, out of range, invalid profile file, etc.) stop the script right away with an error message.
- Everything is written to `aoo-farm-attack.log`.

## Fine-tuning the taps: config.txt
The script taps two points that depend on the map: **POINT 1 - the city** (RED circle in the check screenshot) and **POINT 2 - the Attack button** of the city menu (GREEN circle). If a circle is not on its target, edit `config.txt` (next to the script). Each point has its own pair of offsets, all 0 by default:

```
CityOffsetX=0
CityOffsetY=0
AttackOffsetX=0
AttackOffsetY=0
```
- **Directions are those of the SCREEN, not the game's map coordinates:** X offset positive = the point moves to the **right**, negative = **left**. Y offset positive = **down**, negative = **up**.
- Unit: pixels on a 1080x2340 screen (scaled automatically on other screens). The circles are about 90 px wide: use them as a ruler. Allowed values -400 to 400.
- Example: the red circle sits 50 px above the city center -> `CityOffsetY=50`. The green circle is 30 px left of the Attack button -> `AttackOffsetX=30`.
- The label next to each circle shows the offset in use. Restart the script and check the circles again after every change.
- If the file has anything else than comments and these four lines, the script stops with an error. If you delete it, it is created again with zeros.
- "Mettersi in Cammino" (March) and Back are fixed buttons and are not affected.

## Limits
- It does **not read the city's resources**: it cannot tell when it is empty. Check from time to time with Scout in the game. Resources protected by the warehouse cannot be looted.
- It only attacks the city you prepared on the map (always the same screen spot); it does not heal troops, gather or handle events.
- Windows only.
- Calibration really performs the taps in the game (including sending an army).

## Troubleshooting
- "No phone found": cable, USB debugging, confirmation on the phone; try another cable/port.
- It taps the wrong button: run again with `Start-AOO-Farm-Attack.bat -Calibrate`.
- Parameters to skip the questions: `-Armies 4 -March 20 -Attacks 1 -Minutes 0 -Yes -AcceptRisks`.
- With several phones plugged in you choose which one to use (`-Serial <serial number>` to pick it from the command line). For two phones at once open two windows, one per phone.
