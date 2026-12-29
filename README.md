# Semester Zero

A 20-mission, third-person city game built with Godot 4.8. Play as **Mira Sen**, a college radio sound recordist with ₹80, 32% attendance and an old scooter called Basanti. Make roll call, take a biryani delivery, or pick up radio work across Nova Nagar.

![Semester Zero title screen](docs/images/start.png)

## Play

[Play in your browser](https://harshitchaudhary1707.github.io/semester-zero/) · [Play on itch.io](https://alphabeast1707.itch.io/semester-zero) · [Download for Android](https://alphabeast1707.itch.io/semester-zero#download)

- **Android** — Transfer `SemesterZero.apk` to a 64-bit ARM Android phone and tap it to install the debug build. Play in landscape. The APK includes all game assets and runs offline.
- **Mac** — Double-click `Play Semester Zero.command`. It starts a local server with Python 3 and opens the game in your browser.
- **Other desktops** — From the project folder, run `python3 -m http.server 8796 --bind 127.0.0.1 --directory play` and open `http://127.0.0.1:8796/` in a WebGL 2 browser.
- **Godot** — Import `game/project.godot` in Godot 4.8 and press F6 with the Campus scene open, or press F5 from the project.

![Mira at Old Market](docs/images/old-market.jpg)

## Driving in Nova Nagar

Use **E** beside a vehicle to get in. **W** accelerates, **A / D** steer, **S** slows and reverses, and **Space** brakes. Stop before pressing **E** to park. On a touchscreen, use the stick and **Brake**.

Basanti leans into turns, the three-wheel auto turns tightly and the sedan has a higher top speed. Hard braking shifts weight forward. Watch the red brake lights and white reverse lights, and listen for the tyres as you approach the grip limit. A glancing scrape leaves more of your forward speed intact than a head-on impact.

[Watch the driving preview](docs/images/vehicle-preview.mp4)

![Vehicles on the Neon Strip](docs/images/city-vehicles.png)

## Cash and earnings

The green counter beneath the radar shows Mira’s cash. Press **B**, tap the balance or choose **Wallet** from the pause menu to see payments and tips. **Total earned** excludes the ₹80 you start with.

![Mission payout and balance](docs/images/mission-payout.png)

After a paid mission, return to the street to see the reward and the balance count up. The payment is saved when you earn it. Opening an old receipt never pays twice.

![Wallet and payment history](docs/images/wallet.png)

## Picture Abhi Baaki Hai

Press **M** in Explore City and choose pins **15–20**. Start anywhere. Each of the five crew missions gives you an extra take in Housefull. You can also start the premiere immediately with three takes.

![The six premiere missions](docs/images/premiere-map.png)

| Mission | How to play | Pay |
| --- | --- | ---: |
| 15 · Meter Down | Bring a ride to Old Market, brake and press E. Beat Chotu through six arches before he reaches Violet. | ₹680 |
| 16 · Do Gaadi Door | Follow Rex’s sedan from Riverside. Stay 9–32 m behind, then check the boot at Seva. Four seconds out of range blows your cover. | ₹720 |
| 17 · Gully Step | Dismount at Violet and press E. Hit A, S or D in the green band, or tap the matching pad. Land six of eight moves. | ₹540 |
| 18 · Reel Overboard | Leave your ride on the bank. Swim to three orange flags in any order and hand the film back at the ramp within 53 seconds. | ₹800 |
| 19 · Handle With Pyaar | Drive the projector home from Jheelpur. Stay below 36 km/h, avoid impacts and stop at the ghat to unload. | ₹850 |
| 20 · Housefull | At Riverside, press E or tap Lock Focus when the images align. Focus three reels, then choose the sponsor or the crew. | ₹1,100 |

![A race against Chotu](docs/images/meter-down.png)

![Gully Step at Violet](docs/images/gully-step.png)

![The premiere at Riverside](docs/images/housefull.png)

The cast speaks Hinglish with captioned conversations. Gully Step and Housefull use the bundled music and timing cues.

## Beyond Ferry FM

Turn right at the end of the iron bridge and follow the quay to Jheelpur. The road climbs through a covered section of Kaal Pass before descending into Devgarh. Pull off at Relay 04 and jump onto the service deck on foot.

![Basanti at the entrance to Kaal Pass](docs/images/route-drive.png)

The ferry investigation follows a family charged for a cancelled ferry. Mira traces their receipts to the waterworks, then decides who gets the evidence. The game saves her decision.

The segmented meter shows health. The gold line beneath it shows stamina. Press **P** or **Esc** to pause without triggering dialogue. Settings includes master, music and dialogue levels, camera speed and three radar modes. The rotating radar follows the camera and zooms out at speed. Tap it or press **M** for the mission directory.

![Race against the depot crew](docs/images/city-rival.png)

In **Aakhri Local**, stop the auto outside Seva Clinic to collect the inhaler and recover health. In **Raasta Saaf**, choose the race after clearing the first roadblock. Cross the entrance, summit and exit markers in a vehicle. Beat the red jeep within 24 seconds to keep one guard away from the depot. Missing the deadline leaves all three guards in place.

## Contribute

Mission writers, Godot developers, artists, and playtesters can open issues and pull requests. [Contributor guide](CONTRIBUTING.md)

Original project source and documentation are MIT licensed. The browser distribution includes the engine and font notices. [License](LICENSE) · [Credits](play/licenses/README.txt)

## Opening broadcast and sound

**Start Story** opens a three-shot radio introduction on a fresh save. Key Mira’s mic to go into roll call, or use **Skip Intro**. **Continue** shows your current checkpoint. The menu reads your completed missions and wallet from your local save. **Play Intro** or **Replay Intro** replays the opening without changing your checkpoint. Sound starts after a click or tap. The **Sound On / Sound Off** button controls the whole mix and remembers the setting. The opening theme, character voices, and musical cues are bundled with the game. Dialogue cards retain their captions.

## Controls

| Action | Desktop | Touch |
| --- | --- | --- |
| Walk or steer | WASD or arrow keys | Left stick |
| Run | Hold Shift while walking | Push the stick to its outer edge |
| Accelerate or reverse Basanti | W or S | Stick up or down |
| Jump on foot | Tap Space | Tap JUMP |
| Dash on foot | Tap Q | Tap DASH |
| Look back while driving | Hold C | Hold LOOK BACK |
| Sound the horn | H | HORN |
| Brake while driving | Hold Space | Hold BRAKE |
| Turn the camera | Drag with the mouse | Drag on the right |
| Board, dismount, speak or check in | E or gold action button | Gold action button |
| Mission map | M or click the minimap | Tap the radar or choose Map & Missions |
| Pause | P or Esc | Pause button |

## The first bell

Follow the street to the tower on foot or aboard Basanti. Look for Kabir at the canteen if you want to carry his tiffin. Cows and autos can cost time and Aura. Pausing stops the clock.

Check in on time for attendance credit. If the bell rings first, keep going. Iyer gives you a choice at the tower. Named dialogue cards show each speaker’s line and portrait. The game pauses during conversations so you can read and choose a reply. The receipt records attendance, Aura, and Kabir’s trust. Choose **Next job / Pehli Salary** on the receipt. If you put it off, pause and choose **Pehli Salary** later.

## Pehli Salary

Accept Pappu’s shift to start on Basanti at the clock-tower stand. Follow the marker to his green awning, brake to a stop and choose **Load biryani**. The steel handi appears on the rear rack. Ride to Campus Radio, stop beside the counter, then choose **Hand over**. If you dismount, the marker leads you back to Basanti.

The fare is ₹120. Keep at least 80% of the biryani intact to earn a ₹35 tip. Fast turns, hard braking, collisions and taking the speed table at speed can shake the pot. The receipt shows the fare, tip and new wallet balance. Both attendance outcomes and detention qualify for the shift.

The game saves progress locally while you play and when the mission ends. Browser saves belong to the browser profile and local server address. Native saves use Godot’s user data folder. A save from the first prototype resumes with its attendance and friendships intact. Completed roll calls can take the new job immediately. Replay asks before replacing the run.

## Project

Mira has articulated legs and arms, a ponytail, a recorder bag and a riding helmet. Original 3D geometry, textured storefronts and foliage form the Campus block. Jolt handles street and traffic collisions. The scooter controller models wheelbase, steering angle, traction, braking and lean. Static scenery uses MultiMesh batches. The title image, dialogue portraits, storefront textures and neem tree artwork are generated assets. The Barlow Condensed and IBM Plex Mono fonts include their OFL licenses in `game/art/type`.

`game/data/roll_call.json` and `game/data/pehli_salary.json` contain mission dialogue, starting values and pay rates. The scripts in `game/scripts` build the world, control movement and progression, and render the interface. The Web and Android export presets are in `game/export_presets.cfg`.

## Explore City

Choose **Explore City** on the title screen or **Explore City** in the pause menu. The story clock pauses while you explore. **Return to Campus** restores Mira and Basanti to their story checkpoint after your assignment and any patrol alert end.

The campus roads connect to Old Market, Neon Strip and Riverside. The iron bridge leads to Ferry FM. Open the city map to see the street network, your objective, Basanti and Seva Clinic. Select an activity symbol on the map or its matching story in the directory to see its location and status. During a mission, the gold objective follows your next stop. Press **M** or tap the radar to open **Mira’s Story**.

Five storylines group the 20 missions. Pick any unfinished city mission and select **Meet** to hear the offer. **Set Route** marks the meeting point without accepting it. Follow the gold line, brake and press **E** or tap the action button. Pavement rings mark nearby contacts. Look for the name and mission in the upper left, then approach on foot. A pair of dots on the radar marks a shared meeting point. After a payout you can roam freely or pick another contact.

![Mira’s story map](docs/images/story-contacts.png)

Your closing line in **Hero Entry** reaches Rex. Your decision in **Hisaab Barabar** changes who contacts Raju. In **Gumshuda Awaaz**, use **1–3** or tap the clips to cut or restore them, **Space** to preview and **E** to save. Return the original to the clerk and choose between Tani’s broadcast and Raghav’s screening. The person who helps you at the lake depends on that choice.

![The tape deck at Violet Arcade](docs/images/story-edit.png)

Switch to **Places** for eight stops including the clinic, tea counter, ferry, scooter pickup and two camera spots. **Clear** removes a route. One contract can be active at a time. To change an accepted contract, pause and choose **Current Mission** and **Leave Mission**.

![Reel Raghav’s film shoot](docs/images/story-film.png)

| Assignment | What you do | Pay |
| --- | --- | --- |
| Raasta Saaf | Clear the Jheelpur and Devgarh checkpoints for an ambulance. Face guards and press F or tap Fire. Use crates for cover and dash when the guard’s bar turns yellow. | ₹950 |
| Jheel Ka Signal | Ride through the Riverside east gate to Jheelpur. Swim to the buoy. Match both traces with A/D for time and W/S for gain. Press E to recover the log, then compare the alarm with the tickets. | ₹620 |
| Pahaad Par Relay | Climb Kaal Ridge, jump onto the relay deck (Space on keyboard), then swim out to Dev Tal and report in Devgarh. | ₹760 |
| Aakhri Local | Drive the night auto, identify the booking at Violet and deliver three passengers to Riverside. | ₹380 |
| Gumshuda Awaaz | Trace a lost recording from the market to an arcade deck and return it to the ferry clerk. | ₹480 |
| Hisaab Barabar | Follow Chotu’s auto, confront Motu at the bridge and bring both witnesses to face Rex at Ferry FM. | ₹550 |
| DJ Nahi Aaya | Dismount at Violet Arcade, identify Tani’s backup station, then perform on the Ferry FM deck. Land four downbeats or lead the front row in a chant. | ₹450 |
| Hero Entry | Find Reel Raghav’s film unit beyond the ferry stage. Hold a pose inside each moving light and choose Mira’s last line. | ₹300 |
| Bazaar B-Side | Dismount and stand still to record the market bell and the arcade chime. | ₹90 |
| Wrong Frequency | Recover the station reel, escape Loop Crew or share the stage mic with them. | ₹160 |
| Last Ferry Live | Ride Basanti through both gates, brake at the stage and press E. Go live in the green gap between horns before the 65 seconds run out. | ₹210 |
| Carbon Copy | Collect Raju’s ledger from Rex, drive through both witness readers and show the stamped ledger to Constable Pawar. | ₹320 |

**Hisaab Barabar** starts at Nagar Motor Stand in any ride, including Basanti. Brake and choose **Hear Rex Out**. Keep the yellow auto in sight and watch the red sedan on the map. When Chotu pulls over, compare his receipts. At the bridge, decide what evidence to show Motu. The two witnesses join you at Ferry FM for a choice between signed refunds and a live admission. The game saves the outcome. Losing the auto or getting boxed in lets you retry that leg.

The game includes 148 pre-recorded Hindi and Hinglish clips from Sarvam Bulbul v3. No voice service or account is needed to play. The dialogue cards highlight the current speaker. In the Rex showdown, **Replay Lines** plays the exchange again. [Recording guide](game/VOICE_AUDIO.md)

**DJ Nahi Aaya** displays the ident as a note pattern as well as playing it. The rhythm route counts in for four beats. Tap the pad or press **E** on four of the next eight beats. The crowd route uses **1** for low and **2** for high, or the two touch pads. Missing the beat leaves the saved receiver lock intact.

**Hero Entry** uses the gold action button or **E** to strike a pose. Stay still inside the light until the shutter clicks. A retake repeats the current mark. Your choice of closing line appears on the final card.

An auto and a sedan wait at **Nagar Motor Stand**, just north of the Old Market radio desk. Walk alongside either and press **E** or tap **Drive**. You can also board civilian autos and sedans on their routes. The auto turns more tightly. The sedan has a longer wheelbase and higher top speed. Stop and use **Park** to step out. Parked vehicles and your current driver’s seat survive a reload.

In **Carbon Copy**, take either vehicle to Rex at the stand and select **Take Ledger**. A police car with flashing lights and Chotu and Motu’s maroon sedan follow you through live traffic. The HUD gives their distances. Drive through the gold readers at Market and Violet, then brake at Pawar’s desk to show the evidence. If the patrol holds you stationary for long enough, Raju offers a fresh copy for another attempt.

Crashing Basanti costs health. Colliding with pedestrians, traffic or the patrol jeep at speed can draw a police response. Each additional patrol level dispatches another officer, up to five. The radar and full map hide police positions, even during a chase. When officers lose sight of Mira, the HUD shows how long their search will last. Rival tags also cost health. Sprint and dash consume stamina, which recovers while walking or riding. Stop at Seva Clinic for first aid or listen for the guitarist at the Riverside sunset bench to catch your breath. A clinic recovery or written warning preserves your wallet.

City checkpoints include the active assignment, its progress and each completed payment. The assignment data lives in `game/data/city_jobs.json`. The debt and semester deadline remain story context for later days.

## Repository history

The initial public-release history is a retrospective import of the prototype. Its milestone author dates span July 16 through December 22, 2026. The commit timestamps record the December import.
