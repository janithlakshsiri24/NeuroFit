# NeuroFit Physical Android Device QA

Use this checklist with the signed arm64 release APK:

- **APK:** `neurofit_app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
- **Package:** `com.janithlakshsiri.neurofit`
- **Firebase project:** `neurofit-b526e`
- **APK size at handoff:** 94,415,925 bytes

These are test steps, not claims that device QA has already passed. Record each
result on the target phone. Never put account passwords or private health data
in screenshots or this checklist.

## 1. Installation and launch

1. Record the phone model, Android version, date, and APK version shown by the
   app/system settings. Confirm the APK is the arm64 release artifact named
   above.
2. For USB installation, enable Developer options and USB debugging, connect
   the phone, approve the debugging prompt, and check that `adb devices` lists
   the device as `device` (not `unauthorized`). From the repository root run:

   ```powershell
   adb install -r neurofit_app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
   ```

   Alternatively, copy the APK to the phone and open it with a file manager;
   allow installation from that source if Android prompts. For a Flutter
   development install, use `flutter install` from `neurofit_app/` and confirm
   that the installed build is the intended release before testing release
   behavior.
3. Launch NeuroFit. Confirm the app opens without a crash and the package is
   `com.janithlakshsiri.neurofit` (for example, check App info or run
   `adb shell pm list packages | findstr neurofit`).
4. **Firebase path:** sign in using a controlled test account. Confirm login
   succeeds against project `neurofit-b526e`, the expected Home/onboarding
   destination appears, and signing out returns to the authentication flow.
   Enter credentials only on the phone.
5. **Offline path:** select **Continue in Offline Demo**. Confirm the app shows
   its local-mode state, permits the supported local workflows, and does not
   represent offline activity as Firebase-synced.
6. Record install/launch, Firebase sign-in, sign-out, and Offline Demo results.

## 2. Vision Coach camera, framing, and mirroring

Grant camera permission when prompted. The coach currently prefers the front
camera when available. Keep the phone stable and use the exercise card's
required camera-view label; test the front-camera preview and overlay together.

1. **AI Live Form:** test Squat, Push-Up, Plank, and Bent-Over Row individually.
   For each, confirm the badge says **AI Live Form**, the camera starts, the
   framing/view cue is understandable, and the correction changes in response
   to deliberately good versus visibly incorrect form. Do not treat the cue as
   medical advice.
2. **Rep & Tempo:** test Calf Raise and Jumping Jacks. Confirm the badge says
   **Rep & Tempo**, the rep count changes with complete repetitions, and the
   HUD states that posture is not being graded for this tier.
3. **Guidance Mode:** choose one bench or cable exercise, such as Bench Press or
   Cable Row. Confirm the badge says **Guidance Mode**, no “good form” grade or
   rep accuracy claim is displayed, and the exercise guide/demo option is
   available when a tutorial result exists.
4. **Front-camera mirroring:** while previewing the front camera, move one arm
   left/right at a time. Confirm the mirrored preview/skeleton overlay remains
   aligned with the on-screen body. Repeat with the other arm. If the phone
   offers a rear-camera selection, compare it as well; otherwise record that
   only the app's preferred front camera was tested.
5. **Landmark visibility gate:** begin with the full body visible. Then move a
   required joint out of frame or partly occlude it. Confirm analysis stops
   counting/ grading from missing joints and shows the framing correction (for
   example, **Camera framing** / **Step back so your … stay in the frame**).
   Restore visibility and confirm feedback resumes without a jump in rep count.
6. **HUD legibility:** check the dark translucent HUD against bright and dim
   backgrounds, including the exercise name, tier/view badges, rep/hold value,
   cue, retry, and start/stop controls. Verify camera footage remains visible
   behind the overlay.
7. **Rep/hold accuracy:** perform at least 10 deliberately countable reps or a
   timed hold per applicable exercise. Compare the displayed count/time to a
   manual tally; record the exercise, camera angle, manual result, app result,
   and any false count or missed cue. Repeat once after repositioning the phone.

## 3. Health Connect permissions and adaptive readiness

Use Health Connect on Android and test with data already available there. The
app can only read signals that the phone/provider exposes and that the user
grants.

1. Open Home before granting health access. Confirm unavailable measurements
remain `—`; the app must not invent a readiness score from missing values.
2. Start the Health Connect permission flow. Grant the available read
permissions individually: HRV, resting heart rate, sleep, and active energy.
If a signal is unsupported or absent from the phone, record that explicitly.
3. Return to Home and refresh/sync. Confirm the Health Connect status updates,
available inputs are reflected in the readiness details, missing inputs remain
identified, and the adaptive workout suggestion follows the measured score.
4. Deny a permission, then revoke one previously granted permission in Android
Health Connect settings. Return to NeuroFit and refresh. Confirm the missing
signal/disconnected state is clear and no stale value is presented as current.
5. Disable network access and repeat the Home check. Confirm **Local Mode** or
**Health Connect Disconnected** appears as appropriate, local data remains
available, and readiness is `—` when no scorable measurements are available.
6. Record which permissions and signals were available; do not record actual
personal readings in shared evidence.

## 4. YouTube tutorial playback and Picture-in-Picture

These checks require network access and an available tutorial result.

1. Open an exercise detail or Guidance Mode exercise and start its embedded
   YouTube tutorial. Confirm video and audio playback, inline pause/play, and
   seek controls work.
2. While playback is active, open Vision Coach from the relevant exercise flow.
   Confirm tutorial playback pauses while camera coaching is active. Return to
   the tutorial and confirm it remains controllable and can resume.
3. Return to the tutorial player and tap its Picture-in-Picture control. Confirm
   Android enters PiP, the video continues in the floating window, and returning
   to the app restores the player. If PiP is unavailable/disabled on the phone,
   record that separately rather than marking the app behavior as passed.
4. Repeat once with network disabled or an unavailable video result. Confirm
   the app gives a recoverable empty/error message rather than a crash.

## 5. Navigation, UI, and accessibility at 100% / 130% text scale

1. At the phone's standard font setting, visit all five bottom-bar slots:
   **Home**, **Workouts**, **+ Vision Coach**, **Activity**, and **Profile**.
   Confirm each destination/action opens correctly, the selected tab is clear,
   child screens do not show duplicate bars, and Back returns to the prior
   destination.
2. Confirm Home metrics remain `—` when unavailable; Workouts filters and
   actions respond; Activity filters show local history/empty states; Profile
   account and privacy actions remain reachable.
3. In Android Settings → Display (the exact wording varies by Android version),
   set font size to approximately **130%**. Force-close/reopen NeuroFit and
   repeat the five-slot navigation plus the main Home, Workouts, Activity,
   Profile, and Vision Coach flows.
4. Check for clipped readiness values, labels, dialogs, inaccessible buttons,
   overlapping controls, and HUD cues obscured by system bars. Confirm icon-only
   actions expose meaningful accessibility labels through TalkBack or the
   Android accessibility scanner if available.
5. Restore the normal font size after testing. Record any overflow, clipped
   content, target-size issue, or screen-reader label that needs correction.

## Result record

For each numbered section, record **Pass / Fail / Blocked**, device/OS, steps
actually run, concise observations, and evidence location. Mark unavailable
hardware, permissions, accounts, or network as **Blocked**; do not convert an
untested item into a pass. Remove or redact account names, tokens, email
addresses, and personal health values from screenshots before sharing.
