# ClassTrack — Requirements Coverage, Security (P8) and Evidence Checklist

This document maps the assignment requirements (FR1–FR9, NFR1–NFR4,
P5–P8) to the files that implement them, records the security risks and
protections for P8, and lists honestly what the code already provides
versus what still has to be captured/produced by Abdallah for R1–R10.

> No test results, coverage percentages, screenshots, measurements or
> links are claimed here. Those must come from running the app and
> `flutter test` on Abdallah's own machine (see the R1–R10 checklist).

---

## 1. Functional requirements (FR1–FR9)

| ID | Requirement | Where it is implemented |
|---|---|---|
| FR1 | Sign up / sign in with Firebase Authentication; role stored in `users` and opens the correct home | `lib/feature/auth/domain/repo/auth_repo_interface.dart` (`FirebaseAuthRepository`, writes `users/{uid}` with `email`, `name`, `role`, `studentId`, `section`); `lib/feature/auth/data/model/app_user_dto.dart` (`UserRole`); `lib/feature/auth/presentation/view_model/auth_view_model.dart`; `lib/feature/auth/presentation/view/screens/auth_screen.dart`; `lib/app.dart` (auth gate → teacher or student home) |
| FR2 | Teacher creates a class and gets a join code; student joins with the code (`classes`, `enrollments`) | `lib/feature/classes/domain/repo/class_repo_interface.dart` (`createClass`, `joinClassByCode`; writes `classes/{id}`, `join_codes/{CODE}`, `enrollments/{classId_uid}`); `lib/core/utils/attendance_rules.dart` (`generateJoinCode`, `normalizeJoinCode`); `lib/feature/classes/presentation/view/screens/create_class_screen.dart` (shows code + QR); `lib/feature/classes/presentation/view/screens/student_classes_screen.dart` (enter code or scan QR) |
| FR3 | Teacher starts a session (Mode 1 or 2), sets radius; app saves teacher GPS, `startTime`, `expiryTime = startTime + 2 min` (`attendance_sessions`) | `lib/feature/attendance/domain/repo/session_repo_interface.dart` (`startSession`); `lib/feature/attendance/domain/repo/location_repo_interface.dart` (teacher GPS); `lib/feature/attendance/presentation/view_model/teacher_view_model.dart` (`startSession` gets location, then starts session); `lib/feature/attendance/presentation/view/screens/start_session_screen.dart` (mode + radius slider 10–100 m, default 25 m); `lib/feature/attendance/data/model/attendance_session_dto.dart` |
| FR4 | Mode 1: location permission, current position, distance shown, PUNCH IN, clear message (accepted / outside / expired / already recorded) | `lib/feature/attendance/presentation/view/screens/punch_in_screen.dart`; `lib/feature/attendance/presentation/view_model/student_view_model.dart` (`punchIn`); `lib/core/utils/attendance_rules.dart` (`decidePunch`, `haversineMeters`, `isInsideRadius`); `lib/feature/attendance/domain/repo/location_repo_interface.dart` (permission flow, `LocationException` kinds) |
| FR5 | Mode 2: five MCQ questions created in the app and stored in Firestore; countdown; all five answers required; score /5 calculated and saved | `lib/feature/quiz/presentation/view/screens/quiz_builder_screen.dart` (exactly 5 questions × 4 options); `lib/feature/attendance/domain/repo/session_repo_interface.dart` (`saveQuizTemplate`/`loadQuizTemplate` under `classes/{classId}/quiz_templates/default`, questions copied into the session); `lib/feature/quiz/presentation/view/screens/quiz_screen.dart` (submit disabled until all 5 answered); `lib/core/utils/attendance_rules.dart` (`calculateQuizScore`, `allAnswered`, `canSubmitQuiz`) |
| FR6 | Each attempt saved once in `attendance_records` with time, location, distance, status and `quizScore` (Mode 2) | `lib/feature/attendance/domain/repo/session_repo_interface.dart` (`submitRecord`, document id `{sessionId}_{uid}`, `recordedAt` server timestamp); `lib/feature/attendance/data/model/attendance_record_dto.dart`. Note: stored status is `present` or `rejected`; "absent" is not stored — it is derived after the session closes (enrolled student with no record) |
| FR7 | Backend validation: Security Rules allow a record only if the session is active, the student is enrolled, there is no record yet, and the student writes only their own record | `firestore.rules` (see §4). Record creation checks session exists, `isOpen`, `request.time < expiryTime`, `uid in session.memberIds`, id equals `{sessionId}_{uid}`, `studentId == uid`, field ranges, `recordedAt == request.time`; records are immutable (no update/delete) |
| FR8 | Teacher dashboard shows the attendance list in real time (stream) and quiz results after the session closes | `lib/feature/attendance/presentation/view/screens/live_dashboard_screen.dart`; `lib/feature/attendance/domain/repo/session_repo_interface.dart` (`watchRecords` stream, `watchSession`); `lib/feature/attendance/presentation/view_model/teacher_view_model.dart` (`recordsFor`, `watchSession`) |
| FR9 | MVVM + Repository: no Firestore/location code in widgets; ViewModels receive repositories through constructors | `lib/feature/*/presentation/view/` (UI only) → `presentation/view_model/` (`ChangeNotifier`, constructor injection) → `domain/repo/` interfaces + `data/repo/` Firebase/Geolocator implementations → `data/model/` DTOs + `domain/entities/`; pure logic in `lib/core/utils/attendance_rules.dart`; wiring in `lib/app.dart` (`MultiProvider`) |

Firestore collections used: `users`, `classes` (+ `quiz_templates`
subcollection), `join_codes`, `enrollments`, `attendance_sessions`,
`attendance_records`.

## 2. Non-functional requirements (NFR1–NFR4)

| ID | Requirement | How it is addressed | Still to verify by measurement |
|---|---|---|---|
| NFR1 | Performance: smooth animations (target 60 fps), UI never freezes waiting for network/AI | Animations are lightweight implicit/explicit Flutter animations (`lib/feature/attendance/presentation/view/widget/countdown_ring.dart`, banner, punch button); all network/GPS/AI calls are `async` behind ViewModels with loading states; QR scanning is on-device (ML Kit) so there is no network latency | Frame rate / jank during animations (DevTools or performance overlay) and AI latency over 10 runs — R4. Not measured yet |
| NFR2 | Security: no secret key in source or bundled `.env`; HTTPS only; least-privilege permissions | No secret keys in the codebase and no `.env`; the AI feature needs no API key (on-device ML Kit); Firebase SDK traffic is HTTPS/TLS and there is no custom cleartext HTTP; location is while-in-use and camera is requested only on the QR scanner screen. See §4 | Screenshot of API-key restrictions in Google Cloud Console if applied — R7 |
| NFR3 | Reliability: errors (offline, location off, permission denied, expired) handled with a clear message, never a crash | `lib/core/error/app_exception.dart` (`AppException`, `LocationException` with kinds: service off / denied / denied forever); ViewModels expose `error` state; `lib/core/widget/state_card.dart` + `lib/feature/attendance/presentation/view/screens/states_screen.dart` show each state with a recovery action (allow permission / open settings / retry); setup-error screen in `lib/main.dart` if Firebase is not configured | Screenshots of each state from the running app — R2/R3/R6 evidence |
| NFR4 | Usability: clear status colours/messages; countdown always visible during a session | Consistent palette (`lib/core/theme/app_theme.dart`: success/warning/error colours), one primary action per screen, `SessionActiveBanner` with countdown on session screens, `CountdownRing` on the dashboard, explicit result messages on punch-in/quiz | Screenshots from the running app — R2 |

## 3. Pass criteria P5–P8

| ID | Criterion | Evidence in code |
|---|---|---|
| P5 | Implicit + explicit animations | Implicit: `AnimatedContainer` punch-in button turning green (accepted) / red (rejected) in `lib/feature/attendance/presentation/view/screens/punch_in_screen.dart`; `AnimatedSwitcher` between active/expired states in `lib/feature/attendance/presentation/view/widget/session_active_banner.dart`. Explicit: `AnimationController` + `Tween<double>` circular countdown ring (120 s → 0) with `vsync` and `dispose` in `lib/feature/attendance/presentation/view/widget/countdown_ring.dart` (also respects `MediaQuery.disableAnimations`); shake on rejected punch-in |
| P6 | AI capability with results shown in the UI | On-device ML Kit barcode/QR scanning via `mobile_scanner` in `lib/feature/classes/presentation/view/screens/qr_scanner_screen.dart`: the student scans the class join QR shown by `lib/feature/classes/presentation/view/screens/create_class_screen.dart` (`qr_flutter`), the scanned code is returned to `lib/feature/classes/presentation/view/screens/student_classes_screen.dart` and used to join the class. No API key, works offline for the scan itself |
| P7 | Unit + widget tests with fake repositories | `test/attendance_rules_test.dart` (19 unit tests: radius incl. `distance == radius` boundary, expiry, remaining/countdown formatting, quiz score, all-answered/can-submit, all `decidePunch` branches incl. one-record rule, join-code generate/normalize, haversine); `test/view_model_test.dart` (12 tests: `StudentViewModel` punch accepted/outside/already-recorded/expired + location failure, quiz score + record, `AuthViewModel` sign-in success/failure, `TeacherViewModel` create/start with fake location, quiz template round-trip); `test/widget_test.dart` (5 widget tests: auth role selector, punch-in outside message, quiz submit disabled until all 5 answered, session banner active + countdown, expired banner). Hand-written fakes implementing the repository interfaces exactly: `test/fakes.dart`. Total: 36 tests. Run with `flutter test` — results still to be captured (R6) |
| P8 | Identify ≥5 security risks and apply protections | §4 below + `firestore.rules` |

### Testing/coverage notes (for R6/R8)

- Run: `flutter test` and `flutter test --coverage` (produces
  `coverage/lcov.info`). Coverage % per file must be read from that
  output — it is **not** stated here because it has not been run yet.
- Deliberately untested paths (honest list for M4): the Firebase
  repository implementations themselves (they need the Firestore
  emulator or integration tests), the Geolocator permission flows on a
  real device, the camera/QR scanner screen, full navigation flows
  (sign-up → create class → start session → dashboard), the live
  dashboard record stream, offline behaviour, and the Security Rules
  themselves (best tested with the Firebase emulator rules unit
  testing library). The pure logic, ViewModel decisions and key screen
  states are covered by the 36 tests above.

## 4. Security risks and protections (P8)

| # | Risk | Where it appears in ClassTrack | Protection applied | Honest residual limit |
|---|---|---|---|---|
| 1 | **Insecure storage** | Auth session, user profile, quiz questions, attendance data on the device | The app stores no passwords or tokens itself; Firebase Auth manages the session. No secrets in `SharedPreferences`/files; attendance and quiz data live in Firestore behind authentication + rules, not in a local database. Nothing sensitive is bundled in the app package | A rooted/jailbroken device or an unlocked phone can still expose the signed-in session. Mitigation would be app-level re-authentication / biometric lock — not implemented |
| 2 | **Exposed API keys** | `lib/firebase_options.dart` (generated by `flutterfire configure`) contains the Firebase API key; a cloud AI key would be a real secret | The Firebase API key is a project identifier, not a secret — real protection comes from Authentication + Security Rules. There is **no** secret key in source and no bundled `.env`; the AI feature is on-device ML Kit, so no AI API key exists at all. Recommended extra step: restrict the key in Google Cloud Console to the Android app (package `com.abdallah.classtrack` + SHA-1) | Anyone can extract the Firebase config from the APK and call the APIs — the rules are what stop abuse, so they must stay strict and deployed. Key restriction is a console step Abdallah still has to do/screenshot (R7) |
| 3 | **Insecure network traffic** | All Firebase Auth/Firestore traffic; location and attendance data in transit | Firebase SDKs communicate over HTTPS/TLS only; the app makes no custom HTTP calls and enables no cleartext traffic. No data is sent to third-party endpoints | TLS protects transport, not the endpoints: a compromised device or account still exposes data. Certificate pinning is not implemented (Firebase endpoints make it impractical) |
| 4 | **Client-only validation** | Radius check, expiry, one-record rule and quiz scoring all run in the app, which a modified client could skip | The same checks are repeated on the backend in `firestore.rules`: record creation requires an open, unexpired session (`request.time < expiryTime`), enrolment (`uid in session.memberIds`), document id `{sessionId}_{uid}` (one record per student, enforced by immutability — no update/delete), `studentId == uid`, matching `classId`/`teacherId`, status in `[present, rejected]`, sane ranges for distance/lat/lng/`quizScore`, and server timestamp `recordedAt == request.time`. Session creation is teacher-only with radius 5–200 m and expiry ≤ start + 3 min; class/join/enrolment writes are similarly constrained; default is deny | Rules cannot recompute the haversine distance (no trig in rules language) or verify that the reported coordinates are truthful — they validate shape, ownership, timing and ranges, not physical truth. Full verification would need a Cloud Function |
| 5 | **Fake (mock) GPS location** | A student outside the room can spoof GPS to appear inside the radius (the core fraud this app exists to stop) | Short 2-minute window, teacher-anchored radius, enrolment + one-record + server-time checks in rules, rejected attempts are also recorded (audit trail), and Mode 2 adds a quiz that must be answered in the same window. Location is requested at high accuracy with a time limit | **Not fully solvable client-side.** Mock-location detection (`isMocked` flag) and Play Integrity / App Attest checks are not implemented, and determined spoofing can bypass them anyway. This is the biggest residual risk; a production version should add integrity checks + server-side distance recomputation in a Cloud Function |
| 6 | **Join code / QR sharing** | Anyone who sees the 6-character join code or a photo of the QR can join the class, then appear as an enrolled student | `join_codes/{CODE}` is **get-only** in rules (`list` is denied), so codes cannot be enumerated from the database; codes are random 6-character alphanumeric; joining creates an enrolment tied to the student's own uid and only adds themselves to `memberIds` (rules check `affectedKeys`, size +1). Session access still requires being in the session's member snapshot | The code is a bearer credential: sharing a screenshot shares access. There is no code expiry/rotation or teacher approval of new members in this version — both are proposed improvements (R9) |
| 7 | **Quiz answers visible in the session document** | `attendance_sessions/{id}` contains the 5 questions **including `correctIndex`**, and enrolled students can read the session document — a technical student could read the answers via the API before answering | Read access is limited by rules to the session teacher and students in `memberIds` (not public, not other classes), and the exposure window is the 2-minute session. The quiz template itself (`classes/{id}/quiz_templates`) is teacher-only read/write | **Real residual weakness:** within the window, an enrolled student using a modified client could extract `correctIndex` values. Proper fix: keep answers in a teacher-only document and score in a Cloud Function (or hash answers server-side). Not implemented because this version has no Cloud Functions; documented here rather than hidden |

Additional least-privilege points: location permission is while-in-use
only; camera permission is requested only when opening the QR scanner;
students can read only their own record, teachers only records of their
own sessions; user profiles are readable only by their owner.

## 5. R1–R10 evidence checklist

What the code in this project already provides, and what Abdallah must
still capture or produce himself. Nothing in the right-hand column
exists yet — it must not be fabricated.

| Output | Code/docs already provide | Abdallah must still capture / produce |
|---|---|---|
| R1 Requirements & design | FR/NFR mapping (§1–2), MVVM + Repository structure (`lib/` layers, constructor injection), Firestore collections list | Draw the MVVM class diagram; put the FR/NFR table in the report in his own words; screenshot/list of Firestore collections from his Firebase console |
| R2 Animation evidence (P5) | `CountdownRing` (explicit `AnimationController` + `Tween`), `AnimatedContainer` punch button, `AnimatedSwitcher` banner, shake on rejection | Screenshots (start/end state) or a short GIF from his running app; short explanation of each animation in his own words |
| R3 AI evidence (P6) | QR scanning with ML Kit via `mobile_scanner` (`qr_scanner_screen.dart`), QR generation (`create_class_screen.dart`), result used to join the class | Screenshots of the input (QR shown by teacher) and the result in the UI (joined class) from his running app; explanation of the chosen feature/package |
| R4 Performance analysis (M3) | Animation/AI design choices to analyse (lightweight animations, on-device AI, async everywhere) | **Measured** frame rate/jank (DevTools or performance overlay), AI latency over 10 runs (average/min/max), offline behaviour test, and the analysis text. No numbers exist yet |
| R5 AI evaluation (D3) | Implemented approach is on-device; §4 (risk 2) covers the API-key angle | Comparison table on-device vs cloud (accuracy, privacy, cost, offline, UX), recommendation and justification, in his own words |
| R6 Test evidence (P7) | 36 tests (`test/attendance_rules_test.dart`, `test/view_model_test.dart`, `test/widget_test.dart`) + hand-written fakes (`test/fakes.dart`) | Run `flutter test`, fix anything that fails on his setup, screenshot the all-passing output, and build the test table (name / what is tested / expected result) |
| R7 Security evidence (P8) | Risk table (§4), `firestore.rules`, no-secret-key design | Screenshot of deployed rules in Firebase Console; screenshot of API-key restrictions if applied; put the risk table in the report in his own words |
| R8 Coverage & attack surface (M4) | Untested-paths list (§3) and attack-surface material (§4: inputs, network calls, stored data, permissions) | Run `flutter test --coverage`, report real coverage % per main file from `coverage/lcov.info`, and write the analysis |
| R9 Critical evaluation (D4) | Honest residual limits in §4 (mock GPS, quiz answers in session doc, join-code sharing, no code rotation) as starting material | Prioritised improvement plan (priority, problem, impact, effort, action, justification) and overall evaluation in his own words |
| R10 Appendix | Project structure and README setup/demo instructions | Git repository link, demo video link (Mode 1, Mode 2, animations, AI feature), personal contribution statement. **No links exist yet** |

Also still required by the assignment and not in this project: the
16 handwritten answers (Task 02), scanned/photographed and attached to
the report, and screenshots showing Abdallah's name or student ID
(e.g. on the profile screen) to prove the app is his own running copy.
