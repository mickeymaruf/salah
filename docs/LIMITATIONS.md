# Limitations

## Tooling in the build environment

- The Expo API and `figma.com` asset hosts were not reachable while building.
  `npx expo install` and parts of `npx expo-doctor` need the Expo API, so package
  versions were taken from `node_modules/expo/bundledNativeModules.json`.
- Figma asset downloads (logo SVG) were blocked. The logo mark is redrawn in code
  from the Figma screenshot. See `docs/DECISIONS.md`.
- Nothing was run on a device or emulator.

## Location and time zones

- Prayer times are absolute instants shown in the device time zone. They are correct only when the
  device is in the time zone of the saved location. After travelling, refresh the location in Settings.
- If reverse geocoding fails (offline), the city is shown as rounded coordinates.
- Onboarding cannot continue without location permission. Manual city entry is on the roadmap.

## Today

- Nothing on Today has been checked on a device.
- The pill's missed fill (#EBC7C0) is calculated from the brief (terracotta 40% over white); Figma draws it only as a circle.
- The prayer sheet scrolls on small screens. The sparkles are positioned for a 390 px wide screen.

- A prayer whose time has passed without a choice stays unmarked. It is not counted as missed, so the percentage kept only reflects what was marked.
  The user can still mark it prayed through proof, which turns it into prayed.

## Alarm

- The proof-first alarm below is disabled (`proofFlowEnabled = false`). The silent reminder flow replaced it; the notes below describe the old alarm.
- Reminder, iPhone: a normal app cannot draw a full screen over a locked or sleeping iPhone. The ask is a Time Sensitive local notification (breaks through Focus, lights the lock screen, no sound).
  Tapping it opens screen 4 or 6. The screens themselves appear on their own only while the app is open. AlarmKit (iOS 26) can show on the lock screen and the Dynamic Island but its alarms
  are built to ring and need a native Swift module, so it is not used. Critical Alerts need an Apple entitlement and are loud. None of this has been run on a device.
- Reminder: iOS keeps 64 pending notifications, so only about 60 asks are planned and repeats are topped up each time the app opens. If the app is not opened for a day, only the first ask of each prayer is left.
- Reminder: a notification can be swiped away, and a repeat is then only a notification again 10 minutes later. Closing a screen that was opened by tapping an ask moves the next ask to 10 minutes from the close.
- Reminder: a prayer is logged as missed only when the app next opens after the next prayer began.
- Reminder: nothing runs in the background to plan more asks. Android plans 30 days ahead (iOS 3), so the asks stop if the app is not opened for that long.
  The first ask of every prayer is kept for the whole month, but the 10 minute repeats only cover the next day or two (400 alarms in all); each open plans them again.
- Reminder, Android: each ask is an alarm-clock alarm, so the status bar shows an alarm icon and the lock screen or clock app may show the next ask as "next alarm".
- Reminder, Xiaomi (MIUI, the Poco F1) and some other phones: when the app is swiped away or cleaned from recents, or the phone restarts with autostart off, the system deletes
  all the app's alarms until the app is opened again. Allow autostart and set battery to "No restrictions" for Salah. The app cannot change these settings itself.
- Reminder, Android 14+: exact alarms are off for new installs. Settings then shows "Exact reminder times: Off"; without it the asks arrive at a rough time.

- iOS has no alarm API for normal apps. Alarms are local notifications. They respect the silent switch,
  Focus modes and Do Not Disturb. Notification sounds are capped at 30 seconds, the tones here are 4 seconds.
  The user can swipe them away. The alarm screen with its looping sound only appears after a tap or
  while the app is open.
- iOS keeps at most 64 pending local notifications. The planner keeps all 35 prayer alarms for 7 days and
  spends the remaining budget on reminders and follow-ups, soonest first. Follow-ups for later days appear as the
  window slides forward each time the app opens. If the app is not opened for several days, only the main
  prayer alarms remain.
- Android uses a high-importance channel with the alarm audio usage. It still cannot show a full-screen
  alarm over the lock screen without native code (a full-screen intent). On Android 12+ exact alarms need the
  "Alarms & reminders" permission (`SCHEDULE_EXACT_ALARM`), which Android 14 does not grant by default.
  Without it notifications can arrive a few minutes late. Aggressive battery managers on some phones
  delay or drop them.
- The alarm screen blocks the Android back button and swipe-to-dismiss while it is open. Closing the app
  stops the sound; the follow-up notifications still fire. The escape hatch is turning off "Require photo proof".
- Expo Go: custom notification sounds and the notification color need a development build (config plugin).
  In Expo Go the system default sound is used. Local notifications themselves work.
- The sounds are short synthesized tones made by `scripts/generate-sounds.js`. No adhan recording is
  bundled because no licensed audio could be obtained offline. The Figma frame shows "Adhan" as the default
  sound. Drop a recording into `assets/sounds/` and register it as described in `docs/FEATURES.md`.
- The alarm opens even when the prayer is long past, as long as it has not been marked.

## Proof

- The default verifier proves that a photo was taken with the in-app camera during this session. It does not
  check what the photo shows. Pointing the camera at a wall passes. The ML Kit verifier (dev build only)
  narrows this but is still a heuristic.
- A camera denied permanently leads to an "Open settings" button. Without the camera the alarm cannot be silenced,
  except by turning off "Require photo proof".
- Proof photos are stored in the app document directory and never uploaded. Uninstalling the app deletes them.
- The verified screen shows the proof photo from the log. If the file copy failed, the cache path is used and the
  OS may clear it later.

## Progress

- Each day bar is 14 px wide, below the 44 px touch target guideline. This is the design: 365 bars must fit in
  one chart. Every bar has an accessibility label with its date and count.
- Days before the first use are not counted as missed. The start date is stored when onboarding finishes. Profiles
  saved before this field existed fall back to the first logged day, or to today.
- The chart was not rendered on a device or emulator. Layout numbers (14 px bars, 3 px gaps, 19 px rows) come from
  the Figma frame.

## Settings

- Changing the calculation method or location changes today's times immediately. Logged prayers are kept as they are.
- "Location" refreshes on tap without a confirmation step. It overwrites the saved coordinates and city.
- The Help screen has no feedback channel because the project has no contact address. Add one in `HelpScreen.tsx`.
- The name can be edited. The photo avatar is the first letter of the name.

## Branding

- `sharp` is a dev dependency used only by `scripts/generate-icons.js`. It is not in the app bundle.
- The icon files were checked as images, not on a device or in a store listing. Android adaptive masks differ by
  launcher; the mark stays inside the safe zone.

## ML Kit verifier

- Needs a development build. The package is a legacy `NativeModules` bridge module. React Native 0.88 runs only the
  new architecture and loads such modules through its interop layer. This was not built or run here. If the
  module fails to load, `getVerifier()` returns the live-capture verifier and the app keeps working.
- ML Kit's base model has about 400 labels and has no "prayer mat" label. The check accepts rug-like or room-like
  labels, so a rug, a carpet, a floor or a room all pass. A photo of an unrelated carpet passes too.
- Labeling runs on the device. No photo leaves the phone.

## Accessibility and visual checks

- Muted text (`ink/muted` #8A867D on `bg/base` #F7F5F0) has a contrast ratio of about 3.3:1, below the 4.5:1 WCAG AA
  level for small text. The color comes from the Figma file and was kept. Darkening it is on the roadmap.
- Layout values were taken from the Figma frames and the code was type-checked and bundled. No screen was rendered on a
  device, emulator or simulator, so no screen was compared with its Figma frame by eye. The icons and splash image were
  rendered and looked at.
- Expo Go on Android prints a warning when `expo-notifications` loads (remote push was removed from Expo Go).
  Local notifications are what this app uses and are not affected.

## Prayer time source

- The Aladhan API was not reachable from the build environment, so the download, parsing against a live response and
  the comparison with `adhan` were not run. Parsing is tested against a sample shaped like the documented response.
- The API returns times in the time zone of the coordinates and the app reads them as device local time. Both match
  only when the phone is in the same time zone as the saved location.
- Start times are shown, not mosque (jamaat) times. Mosque times are set locally and are usually later.
- Tables are cached by month. Changing location by more than about 1 km, the method or the Asr school downloads a new table.

## Manual logging

- A prayer logged by hand looks the same as a photo-verified one. Only the stored photo path differs.
- Logging a prayer on a day before the first use moves the start date back to that day. Every day from there to the
  first use are unmarked and left out of the percentage.
- Choosing Missed on a photo-verified prayer replaces its log row, and so does Clear mark. The photo file stays in the app storage.
- The sheet was built from the Figma frames and type-checked. It was not rendered on a device.

## Manual prayer times

- An edit is one fixed clock time for every day. Calculated times move by a minute or so each day, so edit again when the
  masjid changes its timetable. Seasonal or per-day timetables and jamaat times are not supported.
- Edits are in the phone's clock. If the phone is in a different time zone from the saved location, the edited time is
  read as phone time.
- Edits are stored only on the device (no backup).
- Not yet checked on a device: the wheel feel, the sheet over the Adjust times screen, and the Figma match.

## Standalone build

- `eas.json` and the build steps in the README were written without access to Expo's servers. No build was run, so the first
  build may need adjustments (for example a new `eas-cli` prompt, or a native module that fails to compile).
- The first standalone build activates the ML Kit photo check, which has not been run on a device. If it wrongly rejects a
  genuine photo, turn off "Require photo proof" in Settings, or report it so the labels can be loosened.
- Alarm sounds, the notification color and the notification icon only apply in a standalone or development build.

## Home screen widget

Built with `expo-widgets` (Android Glance, Expo UI components). Needs a development or standalone build; in Expo Go and on iOS the app runs as before and the widget is absent. Not run on a device.

While the widget loads for the first time Android shows `expo_widgets_initial_layout`. `plugins/withWidgetPlaceholder.js` replaces the stock "Loading widget" text with a still copy of the widget. The first
real drawing still needs the widget's JavaScript engine to start, which the app cannot speed up.

Differs from the Figma frames and the brief:

- **The native receiver was not run on a device.** A tap on Missed or Prayed is saved by Kotlin in the app's own process (`SalahWidgetProvider` and `SalahPrayerLog`, written into the Android project by
  `plugins/withWidgetAnswerReceiver.js`), so it is saved even when the app's JavaScript is not running. It writes the log only if `files/SQLite/salah.db` already exists (the app has been opened once) and
  it ignores a tap id it does not understand. If the app is running it saves the same answer again, which changes nothing. The Kotlin was compiled against stubs of the Android classes and its SQL is tested
  against the real schema, but it was never built into the app or run on a phone.
- **The widget redraws only when the app's JavaScript runs.** A tap updates the widget at once, but the countdown, a prayer time that passes and a new day are drawn by the app (`WidgetSync`). With the app
  stopped the widget keeps what it last showed until a tap or the next app start.
- **No transition.** Android widgets cannot animate content: a widget is a set of remote views that the launcher redraws, `expo-widgets` exposes no animation, and redrawing frame by frame would be slow and flicker. The front card does not slide back, the cards behind do not come up, and no new card fades in. The widget just redraws with the new
  front card. iOS has a content transition, but the iOS widget is not set up.
- **Shadows, borders and rounded corners are pictures.** Widget corner radius only works on Android 12 and newer, and there is no border or shadow. So the card stack (with its shadows), the Missed
  border and the pill buttons are PNG pieces (`scripts/prepare-widget-shapes.js`): a left end, a one pixel middle that is stretched, and a right end. Corners stay round at any width. The pieces are drawn
  for the light and the dark scheme at fixed colours, so a colour change in the theme needs the script run again.
- **System font.** The widget cannot load Plus Jakarta Sans (text takes only a weight and a size). It uses the system font at weights 500 and 600.
- **Width follows the launcher.** The widget is 4 cells wide (at least 250 dp), not exactly 342 pt. The cards and the time bar fill the width. Missed and Prayed are one picture row that is stretched, so they are always the same width. The layout has no weights, so each icon and label sits at a fixed distance from the
  outer edge (the Figma position at 342 dp) and is up to about 14 dp off centre between 306 and 408 dp of card width. A button cannot be told "half the row" either, so each half is covered by invisible
  tap areas (two 100 dp areas at the edges and two in the middle). Above about 410 dp of card width a thin strip in the middle of each button does not react to a tap.
- **Tap highlight.** Android flashes a rectangle over a tapped button and the widget cannot turn it off. The pieces at the button ends are drawn in the card colour outside the pill, so the flash stays inside the rounded shape.
- **No header.** The "Today" and "N of 5" labels were removed at the user's request.
- **Right-aligned items** (the question's time, the countdown) sit in a full-width box on top of the left content, because the layout has no spacer weights.
- Widget support in `expo-widgets` for Android is marked as opt-in (`enableAndroid`) and is expected to change.


## Tree

Differs from the Figma frames and the brief:

- **Artwork was exported as a picture, not SVG.** The tools in the build environment cannot download files, so the bare tree is a 1086 px PNG made from a Figma render of layer 22035:4089 (`assets/images/tree-bare.png`), not the SVG.
- **Leaves are thinned and redrawn.** The 3,830 vectors were cut to 700 (every 5.47th in rank order, so ranks stay evenly spread; 696 are in `leafData.ts` because 4 rows were lost while copying the data, and 8 big
  shading shapes over 150 px were left out). Each leaf is its outline cut to 8 points and filled with the average of its gradient, and the kept leaves are enlarged (2.8x small, 1.8x middling) to make up for the missing ones.
  The crown reads as a full tree but is flatter and more angular than the Figma render (no per-leaf gradients), and the leaf shapes are not the originals. Rerun the export from Figma to change this.
- **Leaves grow in groups.** A grow of more than 24 leaves animates in up to 24 groups (each group fades and springs in together, scaling about its own centre) instead of every leaf alone. A small grow, such as one prayer, is one leaf per animation as in the brief.
- **A big fall is not all falling.** At most 60 leaves fall one by one; if more go (days of missed prayers), the rest fade out together at the start.
- **Ground leaves are not saved.** The leaves lying on the grass live in memory, so after the app restarts they are gone until the next fall.
- **Glass card.** No background blur (React Native has no backdrop blur without a new package, and there is almost nothing behind the card to blur), no inner shadows, and the 7% drop shadow is drawn on iOS only (Android elevation is too hard). The two glows and the halo behind the tree are radial fades, not blurred shapes. The gradient edge is a 1.25 px stroke.
- **Colours not in the Colors variables.** The leaf greens belong to the artwork, and the warm glow is the confetti orange (`colors.glowWarm`, `#D9826B`); Figma only says "warm orange".
- **Flame blend.** The flame uses `mixBlendMode: 'multiply'` to hide its white background. It was not seen on a device.
- **Layout is not fixed at 390 x 844.** The tree is centred between the subtitle and the card and is 371/390 (95%) of the screen width on every screen, as in Figma. Only a screen too short to fit it above the card makes it smaller. Text, the card and spacing stay in fixed points, so they do not grow with a wide screen.
- **Day boundary.** A missed prayer today takes today's share of leaves away at once and resets the streak; Figma and the brief give both rules ("counts as prayed / 5 while open" and "a missed prayer makes the day not perfect"), and this is how they were combined.

## Dhikr

- Nothing here has been run on a device. The roll animation, the chart text and the Amiri rendering still need a look on the phone.
- All reward values are placeholders and unverified, so one recitation adds 1 deed (see `docs/DECISIONS.md`). The numbers in the Figma frames (200 deeds today, 12,480 all time) are examples and cannot be reproduced.
- The deeds chart shows a whole month. In a 31-day month the days are about 11 px apart on a 390 px screen (Figma's 26 days are 13.2 px apart). The rotated counts fit. The two-digit day numbers (9 px) nearly touch their neighbours.
  All of them are drawn; none are dropped. Counts of 100,000 or more would not fit in the band above the plot.
- The month arrows are two 44 px touch areas, so their icons are 44 px apart where Figma has them 28 px apart.
- The chart's y-axis lines sit on round numbers below the top of the plot (the highest day plus 20%), so 240 draws lines at 0, 100 and 200 as in Figma, but other months get 0 / 50 / 100 and so on.
- Counting with the screen off is not possible. The counter stays on while it is open.
- The previous-month arrow has no limit, so it can go back to empty months.

## Dhikr with the screen off

- Experimental and never run on a device. The Kotlin was compiled only by the GitHub build. How well a fingernail tap is told from a knock, a step or a bump on a table is unknown: the thresholds (m/s2) are a first guess. Test with the phone lying still, held in one hand and in a pocket, and compare the count with your own.
- Android only. iPhone suspends an app and its sensors when the screen is off, so nothing like this is possible there. Expo Go has no native module either.
- Phone makers' battery savers (MIUI on a Poco F1 especially) can stop the service or the app. Set Salah to "No restrictions" in the phone's battery settings and allow autostart. A running service shows a notification; if it is gone, counting has stopped.
- Reading the accelerometer 200 times a second with the CPU awake uses noticeable battery. The wake lock lets go after 3 hours.
- The count is saved from JavaScript. If Android kills the app while it counts, taps made since the last save (up to about half a second) are lost.
- Swiping the app away stops the service. The Stop button and closing the counter also stop it.

