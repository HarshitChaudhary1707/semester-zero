# Semester Zero

A thirteen-mission, third-person city game built with Godot 4.8. Play as **Mira Sen**, a college radio sound recordist with ₹80, 32% attendance and an old scooter called Basanti. Make roll call, take a biryani delivery, or pick up radio work across Nova Nagar.

![Semester Zero title screen](docs/images/title.jpg)

## Play

- **Android** — Transfer `SemesterZero.apk` to a 64-bit ARM Android phone and tap it to install the debug build. Play in landscape. The APK includes all game assets and runs offline.
- **Mac** — Double-click `Play Semester Zero.command`. It starts a local server with Python 3 and opens the game in your browser.
- **Other desktops** — From the project folder, run `python3 -m http.server 8796 --bind 127.0.0.1 --directory play` and open `http://127.0.0.1:8796/` in a WebGL 2 browser.
- **Godot** — Import `game/project.godot` in Godot 4.8 and press F6 with the Campus scene open, or press F5 from the project.

![Mira at Old Market](docs/images/old-market.jpg)

## Contribute

Mission writers, Godot developers, artists, and playtesters can open issues and pull requests. [Contributor guide](CONTRIBUTING.md)

Original project source and documentation are MIT licensed. The browser distribution includes the engine and font notices. [License](LICENSE) · [Credits](play/licenses/README.txt)

## Opening broadcast and sound

**Start Semester** opens a three-shot radio introduction on a fresh save. Key Mira’s mic to go into roll call, or use **Skip Intro**. **Play Intro** on the title screen replays the opening without changing your checkpoint. Sound starts after a click or tap. The **Sound On / Sound Off** button controls the whole mix and remembers the setting. The opening theme, character voices, and musical cues are bundled with the game. Dialogue cards retain their captions.

## Controls

| Action | Desktop | Touch |
| --- | --- | --- |
| Walk or steer | WASD or arrow keys | Left stick |
| Run | Hold Shift while walking | Push the stick to its outer edge |
| Accelerate or reverse Basanti | W or S | Stick up or down |
| Dash on foot | Tap Space | Tap DASH |
| Look back while driving | Hold C | Hold LOOK BACK |
| Sound the horn | H | HORN |
| Brake while driving | Hold Space | Hold BRAKE |
| Turn the camera | Drag with the mouse | Drag on the right |
| Board, dismount, speak or check in | E or gold action button | Gold action button |
| Mission map | M or click the minimap | Tap the minimap or choose City Map on the phone |
| Phone and pause | P or phone button | Phone button |

## The first bell

Follow the street to the tower on foot or aboard Basanti. Look for Kabir at the canteen if you want to carry his tiffin. Cows and autos can cost time and Aura. The phone pauses the clock.

Check in on time for attendance credit. If the bell rings first, keep going. Iyer gives you a choice at the tower. Named dialogue cards show each speaker’s line and portrait. The game pauses during conversations so you can read and choose a reply. The receipt records attendance, Aura, and Kabir’s trust. Choose **Next job / Pehli Salary** on the receipt. If you put it off, open your phone and choose **New job / Pehli Salary** later.

## Pehli Salary

Accept Pappu’s shift to start on Basanti at the clock-tower stand. Follow the marker to his green awning, brake to a stop and choose **Load biryani**. The steel handi appears on the rear rack. Ride to Campus Radio, stop beside the counter, then choose **Hand over**. If you dismount, the marker leads you back to Basanti.

The fare is ₹120. Keep at least 80% of the biryani intact to earn a ₹35 tip. Fast turns, hard braking, collisions and taking the speed table at speed can shake the pot. The receipt shows the fare, tip and new wallet balance. Both attendance outcomes and detention qualify for the shift.

The game saves progress locally while you play and when the mission ends. Browser saves belong to the browser profile and local server address. Native saves use Godot’s user data folder. A save from the first prototype resumes with its attendance and friendships intact. Completed roll calls can take the new job immediately. Replay asks before replacing the run.

## Project

Mira has articulated legs and arms, a ponytail, a recorder bag and a riding helmet. Original 3D geometry, textured storefronts and foliage form the Campus block. Jolt handles street and traffic collisions. The scooter controller models wheelbase, steering angle, traction, braking and lean. Static scenery uses MultiMesh batches. The title image, dialogue portraits, storefront textures and neem tree artwork are generated assets. The Barlow Condensed and IBM Plex Mono fonts include their OFL licenses in `game/art/type`.

`game/data/roll_call.json` and `game/data/pehli_salary.json` contain mission dialogue, starting values and pay rates. The scripts in `game/scripts` build the world, control movement and progression, and render the interface. The Web and Android export presets are in `game/export_presets.cfg`.

## Explore City

Choose **Explore City** on the title screen or **Radio jobs / Free roam** on Mira’s phone. The story clock pauses while you explore. **Return to Story** restores Mira and Basanti to their story checkpoint after your assignment and any patrol alert end.

The campus roads connect to Old Market, Neon Strip and Riverside. The iron bridge leads to Ferry FM. Open the phone’s city map to see the street network, your objective, Basanti, patrols and Seva Clinic. Select a numbered mission on the map or in the directory to see its location and status. During a mission, the gold objective follows your next stop. Choose **Radio Jobs** to take an unpaid city assignment.

![The nine mission locations on the Nova Nagar map](docs/images/mission-map.jpg)

| Assignment | What you do | Pay |
| --- | --- | --- |
| Jheel Ka Signal | Ride through the Riverside east gate to Jheelpur. Park on shore and swim to the recorder buoy. | ₹620 |
| Pahaad Par Relay | Climb Kaal Ridge, jump onto the relay deck (J on keyboard), then swim out to Dev Tal and report in Devgarh. | ₹760 |
| Aakhri Local | Drive the night auto, identify the booking at Violet and deliver three passengers to Riverside. | ₹380 |
| Gumshuda Awaaz | Trace a lost recording from the market to an arcade deck and return it to the ferry clerk. | ₹480 |
| Hisaab Barabar | Follow Chotu’s auto, confront Motu at the bridge and bring both witnesses to face Rex at Ferry FM. | ₹550 |
| DJ Nahi Aaya | Dismount at Violet Arcade, identify Tani’s backup station, then perform on the Ferry FM deck. Land four downbeats or lead the front row in a chant. | ₹450 |
| Hero Entry | Find Reel Raghav’s film unit beyond the ferry stage. Hold a pose inside each moving light and choose Mira’s last line. | ₹300 |
| Bazaar B-Side | Dismount and stand still to record the market bell and the arcade chime. | ₹90 |
| Wrong Frequency | Recover the station reel, escape Loop Crew or share the stage mic with them. | ₹160 |
| Last Ferry Live | Ride Basanti through both relay gates and stop at the ferry stage within 65 seconds. | ₹210 |
| Carbon Copy | Collect Raju’s ledger from Rex, drive through both witness readers and show the stamped ledger to Constable Pawar. | ₹320 |

**Hisaab Barabar** starts at Nagar Motor Stand in any ride, including Basanti. Brake and choose **Hear Rex Out**. Keep the yellow auto in sight and watch the red sedan on the map. When Chotu pulls over, compare his receipts. At the bridge, decide what evidence to show Motu. The two witnesses join you at Ferry FM for a choice between signed refunds and a live admission. Mira’s phone remembers the outcome. Losing the auto or getting boxed in lets you retry that leg.

The mission’s 29 Hinglish voice clips are bundled for offline play. The actors’ lines were synthesized with Hindi-script readings, individual delivery speeds and [Kokoro Hindi voices](https://huggingface.co/hexgrad/Kokoro-82M/blob/main/VOICES.md). A marker follows the speaking character on the Roman Hinglish cards. Choose **Replay Lines** to hear the exchange again.

**DJ Nahi Aaya** displays the ident as a note pattern as well as playing it. The rhythm route counts in for four beats. Tap the pad or press **E** on four of the next eight beats. The crowd route uses **1** for low and **2** for high, or the two touch pads. Missing the beat leaves the saved receiver lock intact.

**Hero Entry** uses the gold action button or **E** to strike a pose. Stay still inside the light until the shutter clicks. A retake repeats the current mark. Your choice of closing line appears on the final card.

An auto and a sedan wait at **Nagar Motor Stand**, just north of the Old Market radio desk. Walk alongside either and press **E** or tap **Drive**. You can also board civilian autos and sedans on their routes. The auto turns more tightly. The sedan has a longer wheelbase and higher top speed. Stop and use **Park** to step out. Parked vehicles and your current driver’s seat survive a reload.

In **Carbon Copy**, take either vehicle to Rex at the stand and select **Take Ledger**. A police car with flashing lights and Chotu and Motu’s maroon sedan follow you through live traffic. The HUD gives their distances. Drive through the gold readers at Market and Violet, then brake at Pawar’s desk to show the evidence. If the patrol holds you stationary for long enough, Raju offers a fresh copy for another attempt.

Crashing Basanti costs health. Colliding with pedestrians, traffic or the patrol jeep at speed can draw a police response. Each additional patrol level dispatches another officer, up to five. Blue map markers track their positions. When officers lose sight of Mira, the HUD shows how long their search will last. Rival tags also cost health. Sprint and dash consume stamina, which recovers while walking or riding. Stop at Seva Clinic for first aid or listen for the guitarist at the Riverside sunset bench to catch your breath. A clinic recovery or written warning preserves your wallet.

City checkpoints include the active assignment, its progress and each completed payment. The assignment data lives in `game/data/city_jobs.json`. The debt and semester deadline remain story context for later days.

## Repository history

The initial public-release history is a retrospective import of the prototype. Its milestone author dates span July 16 through December 22, 2026. The commit timestamps record the December import.
