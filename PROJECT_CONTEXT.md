# PROJECT CONTEXT: CoreUp (working name), Home Workout App (Flutter)

> **Kisi bhi AI ko yeh poori file de do aur pehle message me likho:**
> "Yeh mere project ka poora context hai. Ise padho, section 12 ke 'Next step' se kaam aage badhao, aur jawab Hinglish me do."
>
> Last updated: 9 Dec 2026 (working name CoreUp, language Hindi + English)

---

## 0. AI ke liye instructions (pehle yeh padho)

- User ka naam/level: Flutter **beginner**. Ahmedabad, Gujarat, India.
- **Language:** Hinglish (Roman Hindi + English). Simple aur seedha jawab do.
- **App name:** abhi working name **CoreUp** hai. Baad me naye naam se change hoga. Naam ek hi jagah rakho (Section 16 dekho).
- **App language:** sirf **Hindi + English**. **Gujarati nahi.**
- **Naam English-style** hi chahiye (Hindi-style naam nahi).
- User ka goal: **income dene wala** app, jo real problem solve kare, bina third-party middleman ke.
- **Chhote steps me kaam karo.** Pehle MVP, phir features. Ek saath 20-30 features mat banao.
- Jo cheez pakki nahi hai use "andaaza" likho. **Numbers aur facts invent mat karo.**
- Kuch bhi banane se pehle Section 9 (Kya NAHI karna) dekho.
- Har session ke end me Section 12 (Progress log) update karwao.

---

## 1. Project ka goal (ek line me)

Ghar par workout karne wale **Indian beginners** ke liye ek simple, lean, trustworthy workout app banana: **Hindi + English**, bina equipment ya 1-2 dumbbell, **core free**, aur **billing me koi dhoka nahi**.

**Positioning:** "Bina gym, bina jhanjhat, bina chhupe charge. Ghar par shuru karo."

---

## 2. Yahan tak kaise pahunche (decision history)

1. Pehle real-life problem wale app ideas manga (middleman-free). Rapido/cloud kitchen jaise models nahi chahiye.
2. User ne kaha ki bahut ideas pehle se market me hain, isliye chhoti/specific problems dekhi gayi.
3. User ne gym app ke premium features se inspiration lene ki baat ki.
4. Internet research kiya (news, surveys, reviews) ki log kin problems par shikayat kar rahe hain.
5. Popular Play Store apps dekhin (India).
6. Income-focused direction: chhote business ko becho (gym/tuition manager) ya niche consumer app.
7. User ne **gym ke bajaye workout app** banane ka decision liya aur existing workout apps ki shikayatein analyze karne ko kaha.
8. Existing apps (JEFIT, Hevy, Strong, Fitbod, HealthifyMe, Cult.fit) ki complaints dekhin.
9. Ek aur AI ka research plan review kiya. Verdict: direction aadhi sahi, par "simple tracking" ko differentiator banana galat, aur asli pain points (billing, free limits, India angle) chhoot gaye thhe.
10. **Final direction:** home-workout app for Indian beginners (yeh file).
11. User ne decide kiya: app **Hindi + English** me hogi, Gujarati nahi. Naam English-style chahiye.
12. Naam par kaafi brainstorm hua. Kai naam (RepBuddy, RepPal, FairFit, Repzo, Fitzeno) me conflict mila. Abhi ke liye working name **CoreUp**, baad me change hoga.

---

## 3. Research findings (jo mila)

**Note:** Data zyada tar Trustpilot, review sites aur comparison articles se hai. Negative reviews hamesha zyada likhe jaate hain. Ise pattern samjho, pakka sach nahi. Reddit/Play Store India reviews seedha access nahi hue.

### Popular workout apps
- Strong aur Hevy sabse high-rated (4.9), Fitbod aur JEFIT 4.8.
  Source: https://www.boostcamp.app/best/workout-apps
- JEFIT ki library 1,400+ exercises; Hevy 400+.
  Source: https://www.jefit.com/blog/best-workout-apps-for-2026-top-7-options-tested-and-reviewed
- Strong = simplest logger, Hevy = social + sasta, Fitbod = auto-generated sessions.

### User ki shikayatein (pattern)
| Problem | Evidence |
|---|---|
| Free tier limit | Strong free me 3 routines, Hevy me 4 (https://www.gymnoteplus.com/blog/best-workout-tracking-apps) |
| Fitbod trial ke baad kaam nahi | https://www.jefit.com/blog/fitbod-vs-strong-vs-jefit-vs-hevy |
| Cancel/billing confusion | Fitbod reviews: cancel ke baad bhi charge, Google Play me alag cancel (https://www.trustpilot.com/review/fitbod.me) |
| Repetitive/generic workouts | Fitbod complaints (https://www.indiehackers.com/post/fitbod-app-review-2026-honest-take-after-real-testing-45d5f07a1b) |
| Bloat/slow/crash | JEFIT users (https://www.saashub.com/compare-jefit-vs-wger) |
| India: coach/upsell, sync mismatch, food photo galat, bujurgon ke liye UI | HealthifyMe Trustpilot (https://www.trustpilot.com/review/www.healthifyme.com?page=2) |
| India: mehnga, non-refundable packages, spam calls | Cult.fit Trustpilot (https://ca.trustpilot.com/review/www.cult.fit) |

**Positive bhi mila:** HealthifyMe ka Indian food database kai users ko pasand hai (isliye yeh ek strength hai).

### Bada pattern
Zyada shikayatein **features ki nahi, business tareeke ki** hain: free me kam, cancel mushkil, sales calls, upsell. Yahi tumhara mauka hai.

### Market context (India)
- India me popular categories: social, AI assistant, entertainment, shopping, payments (Sensor Tower Q2 2026: https://sensortower.com/blog/india-mobile-app-market-q2-2026).
- Top grossing apps me paisa subscription aur "kaam ki cheez" se aata hai.

---

## 4. Target user

- Ghar par workout karne wale (ya karna chahne wale) Indian **beginners**
- Hindi/English comfortable
- Bina equipment ya 1-2 dumbbell
- Baad me: ladies, 40+, bujurg

**Kyun yeh segment:** gym-lifter segment me Hevy/Strong pehle se jeet chuke hain. Home + Indian beginner + local language me bade apps kam focus karte hain. (Yeh nishkarsh hai, **validate karna zaroori**.)

---

## 5. Problem to Solution

| Problem | Solution |
|---|---|
| Free me bahut kam | Unlimited routines, history, graph hamesha free |
| Cancel/billing confusion | Renewal se 3 din pehle reminder, subscription manage ka seedha link, pricing saaf |
| Sales calls, upsell | Sirf OTP login, popup/chatbot nahi |
| Repetitive workouts | Rule-based rotation: pichle 2 sessions ke exercises avoid |
| Bhari/slow app | Lean, offline-first, local database |
| Mehnga AI | Rule-based progression (sab reps hue to badhao) |
| English-only | Hindi + English |
| Bujurgon ke liye UI | Bada font / simple mode |
| Exercise samajh nahi aati | Text steps, common galti, simple image (video baad me) |
| Motivation | Streak, weekly goal, reminder, dost ke saath challenge |
| Progress samajh nahi aata | Simple dashboard: din, weight/reps graph, PR |

---

## 6. Feature list

### V1 (MVP, andaaza 4-6 hafte)
1. Phone OTP login
2. Goal + level select
3. 5-6 ready home plans (no equipment / 1-2 dumbbell)
4. Workout screen: exercise, timer, rest timer, set/rep log
5. Har exercise: text steps, common galti, simple image
6. Progress dashboard (din, graph, PR)
7. Streak + weekly goal
8. Reminders
9. Hindi + English
10. Unlimited routines/history free
11. Honest billing (renewal reminder, manage link)
12. Offline-first, local database
13. Safety line: "Shuru karne se pehle doctor se pooch lo"

### V2
- Ghar ke khane ke calories
- Bada font / simple mode
- Behtar weekly rotation
- Rule-based progression

### V3
- Dost ke saath challenge / leaderboard
- Ladies aur 40+ plans
- Local trainers ke plans

---

## 7. Tech stack (suggestion, final nahi)

- **Flutter**
- Local database: `sqflite` ya `drift` / `isar` (offline-first)
- Auth: Firebase Auth (phone OTP)
- Notifications: `flutter_local_notifications`
- Graphs: `fl_chart`
- Sync/backup (baad me): Firestore
- Localization: Flutter `intl` / ARB files (Hindi, English)

---

## 8. Income (sab test karna, koi number pakka nahi)

1. Sasta yearly plan: extra plans, export, no ads
2. Local trainers ke plans bechne ka option (V3)
3. Gym/physio/health brand tie-up (jab users bahut ho jayein)

**Honest baat:** core free rakhne se income dheere aayegi. India ke paying users ka pakka data nahi hai. 20-30 users se puchhna hai ki wo kitna denge.

---

## 9. Kya NAHI karna (shuru me)

- Gym-owner / trainer connectivity (alag business)
- Photo se calorie AI (mehnga, hard)
- HD video library (kharcha + copyright)
- Poora diet tracker (V2 me)
- Dusre apps ke videos, images, food database copy karna (copyrighted). Free/open datasets ya apna content use karo.

---

## 10. Validation plan (code se pehle, 1-2 hafte)

1. 15-20 logon se puchho jo ghar par workout karte/karna chahte hain.
2. Sawal: kaunsa app use kiya, kyun chhoda, kabhi paise diye, kya sasta yearly plan lenge.
3. Agar 20 me se 5-6 "haan" bolein, tabhi V1 banao.

---

## 11. Risks

- Workout apps me retention kharab hoti hai, isliye streak/reminder shuru se.
- Free core se income dheere.
- Fitness plans medical advice nahi. Doctor wali line + beginner-safe plans.
- Billing/trust promise tabhi kaam karega jab app me sach me follow ho.
- Google Play ki subscription policies check karni hongi.

---

## 12. Status aur Progress log

**Abhi kahan hain:** Prototype UI + core flows ban chuke hain (Onboarding, Home, Workout library via Free Exercise DB, Today plan + active session timer/rest, Progress/History, Profile, Settings). Local persistence, Hindi localization, ready home plans, aur reminders abhi baki hain.

**Next step:** Section 6 (V1 MVP) ke hisaab se ek-ek karke core gaps fill karna: (1) Local storage/persistence, (2) Ready beginner home plans (no equipment / 1–2 dumbbell), (3) Hindi + English language toggle, ya (4) Reminders + safety disclaimer.

| Date | Kya hua | Next |
|---|---|---|
| 5 Dec 2026 | Research + final direction + yeh context file | Survey ya V1 plan |
| 5 Dec 2026 | Working name CoreUp tay. Language Hindi + English (Gujarati hata). | Survey ya V1 plan |
| 9 Dec 2026 | Settings tab updated (Rest timer, Weekly target, Haptics, Export history), Today plan completion fix, aur context `GEMINI.md` + `PROJECT_CONTEXT.md` mein save hua. | Workout tab loading & UX |
| 9 Dec 2026 | Workout tab preload + isolate JSON decode + instant cached images + UX upgrade (header, search clear, 1-tap Add button, No equipment filter fix). | Progress tab dashboard |
| 9 Dec 2026 | Progress tab dashboard built (summary tiles, 7-day Reps/Min bar chart, PRs list, recent workouts history linking to DayDetailScreen). | Offline-first local save (shared_preferences) |
| 9 Dec 2026 | Offline-first persistence added via `shared_preferences` (`LocalStore`): theme, settings, profile, favorites, today plan, workout history, PRs, and onboarding state now persist across restarts. | Ready beginner home plans |
| 9 Dec 2026 | UI animations enhanced (`PressScale` tactile tap, directional `MainShell` tab slides, `ProgressTab` staggered entrance + number count-up, `WorkoutTab` `Today N` bounce, heart pop, pulsing skeleton). | Ready beginner home plans |
| 9 Dec 2026 | Added 6 Ready Beginner Home Plans (`HomePlans`: 4 No-equipment + 2 Dumbbell plans) with preview bottom sheet and 1-tap Add to Today / Start now in Workout tab. | Hindi + English toggle or Safety disclaimer |
| 9 Dec 2026 | Hardened `LocalStore` error handling, added offline exercise JSON caching + `HomeScreen` `listNotifier` sync, `Local save` diagnostic row in Settings, and `test/local_store_test.dart` passing. | Hindi + English toggle or Safety disclaimer |
| 9 Dec 2026 | Fixed SplashScreen Light mode colors (`context.pal`), replaced placeholder Up Next card with dynamic Quick Start/Today card, and added clear Missed indicators in Home `MTWTFSS` strip & Progress 7-day chart. | Hindi + English toggle or Safety disclaimer |
| 9 Dec 2026 | Replaced Home top card with interactive `DailyBonusCard` (`DailyChallengeStore`: 7 rotating daily challenges, built-in countdown timer, 1-tap Done, persisted in `LocalStore`). | Hindi + English toggle or Safety disclaimer |
| 9 Dec 2026 | Added profile photo upload (`image_picker` + `ProfileAvatar` persisted via `LocalStore`), circular reveal route transitions (`CircularRevealRoute` for Profile & DayDetail), and reorganized Settings into Account, Appearance, Workout, Data & Storage, and About. | Hindi + English toggle or Safety disclaimer |
| 9 Dec 2026 | Added Unlimited Custom Routines builder (`RoutineStore`, `RoutineBuilderSheet`, custom sets/reps in `PlannedExercise` & `session_launcher`, persisted in `LocalStore`, `MY ROUTINES` in WorkoutTab) — paid gym app feature offered free. | Hindi + English toggle or Safety disclaimer |
| 9 Dec 2026 | Added 4 Pro workout features free: (1) Dumbbell kg weight + volume/PR tracking, (2) Rule-based Smart Progression + "Beat Last Time" hints, (3) Weekly Muscle Balance tracker, (4) Body Weight & Measurements log with trend chart (`BodyStore`). Also removed duplicate Edit button on ProfileScreen. | Export sheet or Daily reminders |
| 9 Dec 2026 | Redesigned `WorkoutTab` UI/UX with `Plans` / `Exercises` segmented switch, rich thumbnail preview cards (`MY ROUTINES` + `READY HOME PLANS`), and cleaner `0.78` exercise cards with circular `+` quick-add. | Export sheet or Daily reminders |
| 9 Dec 2026 | Simplified & beautified `WorkoutTab` into one cohesive layout: unified filter pills, clean `MY ROUTINES`, cover-photo `HOME PLANS` cards, and clutter-free single `EXERCISES` grid. | Export sheet or Daily reminders |
| 9 Dec 2026 | Fixed Home Plan & Custom Routine `Add to Today` overwriting existing/individual exercises (`ExerciseStore.addAllToday` appends without overriding). | Export sheet or Daily reminders |
| 10 Dec 2026 | Added `Done today` tracking + persistence for Custom Routines (`RoutineStore.markDoneToday`, repeat confirmation dialog in `launchRoutineWithConfirm`, and stepper overflow fix in `RoutineBuilderSheet`). | Export sheet or Daily reminders |
| 10 Dec 2026 | Added all 4 Play-Store-inspired upgrades: (1) Exercise-wise Progress Chart, History & Personal Notes in `ExerciseDetailSheet`, (2) Live `+ Set` & Exercise Notes in `WorkoutSessionScreen`, (3) Multi-format Export (`Summary`/`CSV`/`JSON`) + Restore Backup sheet, (4) Daily Workout Reminders (`ReminderService` + Android desugaring) & Rest Timer Sound toggle. | Release APK build & 15-20 user validation |
| 10 Dec 2026 | Replaced clipped system time dialog with custom dual-clock `ReminderTimeSheet` (Analog Dial + Digital Stepper, `12h`/`24h` toggle persisted via `SettingsStore.use24Hour`, live `ReminderService.nextTrigger` countdown). | Release APK build & 15-20 user validation |
| 10 Dec 2026 | Upgraded `ReminderService` + `AndroidManifest.xml` + `build.gradle.kts` (`compileSdk = 37`) for real device notifications: added `SCHEDULE_EXACT_ALARM`, `exactAllowWhileIdle` (with `inexactAllowWhileIdle` fallback), high-importance channel (`coreup_daily_reminder_v2`), `Send test` + `Allow exact timing` chips in Settings, and verified debug APK install on `TECNO_CK8n`. | Release APK build & 15-20 user validation |
| 10 Dec 2026 | Audited reminder logic & redesigned Settings tab: added `AppLifecycleState.resumed` permission auto-sync (`notificationsAllowed` + `exactAllowed`), `openAppNotificationSettings()` fallback, shared `ReminderService.nextCountdown` rounding + 24h dial midpoint fix, moved Reminder to dedicated `Schedule & Alerts` hero card right under Account, and grouped `Rest sound` + `Haptic feedback`. | Release APK build & 15-20 user validation |
| 10 Dec 2026 | Simplified `SettingsTab` Reminder card by removing `Send test`, `Exact on-time`, `Active` status pill, and `12H/24H` badge while keeping `12h`/`24h` toggle inside `ReminderTimeSheet`. | Release APK build & 15-20 user validation |
| 10 Dec 2026 | Removed old `Weekly target` card from `ProfileScreen` & `SettingsTab` and added redesigned interactive 1–7 day `_WeeklyGoalStrip` with live weekly progress in `WorkoutTab`. | Release APK build & 15-20 user validation |
| 10 Dec 2026 | Applied Option 1 to eliminate Weekly Goal duplication: made `HomeScreen` `weekly goal` ring card tappable to edit `1–7` target via `_WeeklyGoalSheet`, and replaced `WorkoutTab`'s strip with `_QuickWorkoutBuilder` (`HomePlans.generateQuick`: `10m/15m/20m`, `Full Body/Upper/Legs/Core`, `Shuffle`, `Preview & Start`). | Release APK build & 15-20 user validation |
| 10 Dec 2026 | Decluttered `WorkoutTab` by turning `_QuickWorkoutBuilder` into a clean 1-row `Quick Mix` card that opens `_QuickMixSheet` (`10m/15m/20m`, `Full Body/Upper/Legs/Core`, `No equipment`, `Shuffle`, `Add to Today`, `Start now`) sharing helpers with `HomePlanSheet`. | Release APK build & 15-20 user validation |
| 10 Dec 2026 | Updated `DailyBonusCard` & `HomeScreen` to auto-dismiss with toast + staged slide/scale/fade/collapse animation after completion and reappear automatically on the next calendar day (`syncDate` on lifecycle resume). | Release APK build & 15-20 user validation |
| 10 Dec 2026 | Integrated Supabase Auth (`supabase_flutter` + `google_sign_in`) with fully animated `AuthScreen` (Login/SignUp morph, Shake validation, Morph CTA, Google OAuth/native, Guest offline skip), `OtpVerifyScreen` (6-box OTP + Resend timer + Recovery Password Reset), `SettingsTab` Account sign-in/out card, and `io.supabase.coreup://login-callback` deep link. | Supabase OTP template (`{{ .Token }}`) + Google OAuth Client ID paste & APK test |
| 10 Dec 2026 | Added Android `<queries>` (`https`/`http`/CustomTabs) in `AndroidManifest.xml` and `PlatformException`/`MissingPluginException`/clear OAuth provider diagnostics in `AuthService.friendlyError`; rebuilt & installed debug APK on `TECNO_CK8n`. | Supabase OTP template (`{{ .Token }}`) + Google OAuth Client ID paste & APK test |
| 10 Dec 2026 | Configured `SupabaseConfig.googleWebClientId` for native Android Google account chooser popup (`google_sign_in` + `signInWithIdToken`) replacing external browser flow. | Add Android OAuth client (SHA-1) in Google Cloud Console & verify native Gmail popup |
| 10 Dec 2026 | Updated `AuthService` to surface real Android `GoogleSignInException` descriptions instead of masking configuration/credential errors as `"Google sign-in cancelled."`, rebuilt & installed APK on `TECNO_CK8n`. | Verify Android OAuth client (`SHA-1`) + Google Auth Test user & re-test native Gmail popup |
| 12 Dec 2026 | Updated Android `applicationId` from `com.example.coreup` to `com.coreup.workout` in `android/app/build.gradle.kts` to resolve Google Cloud duplicate package+SHA-1 ownership error when registering dedicated `CoreUp` OAuth project. | Add Android Client (`com.coreup.workout`) + Web Client in `CoreUp` Google Cloud project |
| 12 Dec 2026 | Updated `SupabaseConfig.googleWebClientId` to dedicated `CoreUp` Google Cloud Web Client ID (`405670163908-...`) matching `com.coreup.workout` Android client. | Test native Gmail account chooser login on phone |
| 12 Dec 2026 | Moved `Log out` / `Sign in` card to bottom of `SettingsTab` (`_AuthActionCard`) with morphing tap animation (`Log out -> Logging out... -> Logged out` + `CircularRevealRoute` to `AuthScreen`) and integrated verified email badge inside top `_profileTile`. | Release APK build & 15-20 user validation |
| 12 Dec 2026 | Fixed `AuthService` Email OTP edge cases: detect already-registered emails (`identities.isEmpty`) instead of navigating to OTP when Supabase skips sending mail, and removed `emailRedirectTo`/`redirectTo` from OTP requests to prevent Redirect URL blocks. | Supabase Email Template (`{{ .Token }}`) check + APK test |
| 12 Dec 2026 | Updated `OtpVerifyScreen` from 6 boxes to 8 compact animated boxes (`maxLength: 8`, accepts 6–8 digit Supabase OTP codes) matching Supabase's 8-digit OTP tokens (`05725466`). | Verify full Email OTP signup & password recovery on phone |
| 12 Dec 2026 | Switched `OtpVerifyScreen` back to 6 rich animated OTP boxes (`Email OTP length = 6` in Supabase) with staggered pop-in entrance, pulsing active cursor + glow shadow, elastic spring digit entry, and shake on error. | Release APK build & 15-20 user validation |
| 12 Dec 2026 | Auth bug audit & fixes: added typo/disposable email blocking (`tempmail@gl.com`, `gamil.com`, etc.) + live DNS MX domain check (`AuthValidator.verifyEmailDomain`), strict name/email rules, silent Google popup dismiss (`AuthActionResult.cancelled`), OTP app-resume keyboard fix (`_wasPaused` + `_OtpPasteFormatter` long-press paste), and unified top-floating animated toast (`showAuthToast`) replacing inline errors across `AuthScreen` & `OtpVerifyScreen`. | Test & APK verification on phone |
| 13 Dec 2026 | Kept the minimal monochrome open-canvas auth UI (`AppPalette`, no extra cards/toggle pill) and updated page-switching animations in `DepthPushLayer` & `MinimalDepthRoute` to an architectural center split-shutter reveal (`_SplitShutterPainter`, `_InwardShutterClipper`, `_CenterApertureClipper`) across Sign In, Create Account, Forgot Password, OTP, and New Password pages. | Phone UX verification |
| 13 Dec 2026 | Removed `Skip` from Login/SignUp/Forgot (`AuthScreen`) and updated startup flow (`SplashScreen` + `OnboardingScreen`): first install / reinstall runs `Splash -> Onboarding -> Auth -> Home`; repeat launches go straight to `Home`; after logout or mid-auth reopen goes `Splash -> Auth -> Home` without repeating Onboarding. | Test & APK verification on phone |
| 13 Dec 2026 | Updated `AuthService.sendPasswordResetOtp` to verify account existence via Supabase RPC `check_registered_email` before calling `resetPasswordForEmail`, blocking unregistered emails from reaching `OtpVerifyScreen`. | Run 1-time `check_registered_email` SQL in Supabase & test on phone |
| 13 Dec 2026 | Removed `Quick Mix` card from `WorkoutTab` and removed unused standalone `BodyMetricsCard` from `ProgressTab` for a cleaner, focused workout & progress layout. | Pick next enhancement (Home Start CTA / Daily rotating tips / Cloud Sync / Release APK) |
| 13 Dec 2026 | Redesigned `WorkoutTab` cards (`MY ROUTINES` minimal `+` icon-only empty card + sleek routine cards, full-bleed dark-scrim `HOME PLANS` poster cards, and `EXERCISES` cards with group badge + animated squircle `+`/`✓` toggle & active border). | Check on phone & pick next enhancement |
| 13 Dec 2026 | Fixed `MY ROUTINES` header `+` button (removed bulky double-ring empty box) and organized `WorkoutTab` plans into 4 bento categories: `FEATURED WORKOUT` (1 big hero card), `NO EQUIPMENT` (2 compact poster cards + strip), `DUMBBELL PLANS` (wide strip cards), and `EXERCISES` grid. | Verify on phone |
| 13 Dec 2026 | Simplified `WorkoutTab` into a horizontal big-card `ListView` for plans followed by a vertical big-card `SliverList` for exercises; removed extra planning sub-categories, muscle-group tags, and exercise count numbers. | Verify on phone |
| 13 Dec 2026 | Delayed `WorkoutSessionController` timer start until user taps `Start workout` (or top Play) after setting reps/weight, with `READY` state badge; redesigned `WorkoutSummaryScreen` with balanced 2x2 bento grid, concentric celebration hero, unified breakdown card, segmented effort pill bar, and sticky `Done` CTA. | Verify on phone |
| 13 Dec 2026 | Fixed card corner clipping in `WorkoutTab` by replacing `Container(clipBehavior: Clip.antiAlias, border: ...)` with `ClipRRect` + `foregroundDecoration` border and `Clip.none` horizontal lists; enlarged horizontal cards (`222` plan height, `248x132` routine cards) with right-shifted `left: 28` inset, right-side card peek, and scroll dots indicator. | Verify on phone |
| 13 Dec 2026 | Polished `AnimatedNavBar` across both modes (neutral charcoal `#14161A` + `p.accent` pill in dark mode replacing bluish `#2E333C`; crisp white `p.surface` + dark `p.accent` pill + shadow in light mode); refined light mode system status/nav overlay (`app.dart`), `GlassCard` border/shadow, and lighter photo scrim + frosted light action pills in `WorkoutTab`. | Verify on phone |
| 13 Dec 2026 | Added `resizeToAvoidBottomInset: false` on `MainShell` so navbar stays behind keyboard; updated Light mode palette (`#ECEDF1` canvas + stronger slate `_GlowOrb` depth) so cards pop instead of flat white; switched Dark mode `AnimatedNavBar` to frosted obsidian `BackdropFilter` glass + neutral smoked active pill. | Verify via hot restart |
| 13 Dec 2026 | Removed section count numbers (`5`, `2`) on `Personal records` and `Recent workouts` in `ProgressTab`; added `not_static_icons` (`HouseIcon`, `DumbbellIcon`, `ChartSplineIcon`, `CogIcon`, `FlameIcon`, `AwardIcon`, `SearchIcon`, `BellRingIcon`) across navbar, Home, Workout, Progress, and Settings; fixed `"1 days"` pluralization and all remaining `dart analyze` lints/deprecations. | Verify live on phone |
| 13 Dec 2026 | Switched icon pack from `not_static_icons` to `iconsax_plus` (`IconsaxPlusLinear` -> `IconsaxPlusBold` animated morph transitions via `AnimatedSwitcher` and `flutter_animate`) across navbar, Home/Progress streak (`flash_1`), Progress PRs (`cup`), Workout search & favorites (`search_normal_1`, `heart`), and Settings notification bell (`notification`). | Verify live on phone |
| 13 Dec 2026 | Added offline-first Supabase Cloud Sync (`CloudSyncService`, `LocalStore.exportSyncPayload`/`applySyncPayload`/`clearUserDataForAccountSwitch`, 3-way timestamp + non-destructive merge of history/PRs/routines/body log/favorites/profile/settings, startup/resume/2s debounced push, and `Cloud sync` status + 1-tap SQL setup dialog in `SettingsTab`). | Run `user_sync_state` SQL in Supabase & verify live sync on phone |
| 13 Dec 2026 | Hardened fresh reinstall restore in `CloudSyncService`: when `lastCloudSyncAt == null` and local has no workout data, always restore remote profile/settings/reminders/workouts first (preventing `AuthService` fallback name timestamp from overwriting saved cloud settings) and re-schedule `ReminderService.syncFromSettings()`. | Run `user_sync_state` SQL in Supabase & verify |
| 15 Dec 2026 | Fixed post-clear-data/reinstall reminder contradiction: `CloudSyncService` now auto-requests OS notification permission when cloud restores `reminderEnabled == true`, and `SettingsTab._ReminderCard` ties the switch state to `enabled && notificationsAllowed` (`_enableWithPermission`) so the switch never appears ON while notifications are blocked. | Reinstall/run latest build on phone to test |
| 15 Dec 2026 | Added `Start` (live `WorkoutSessionScreen` launch via `DailyChallengeStore.matchExercise` + `onCompleted` auto-complete) and `Add to today` (`ExerciseStore.toggleToday` sync pill) buttons to `DailyBonusCard`, and fixed `toggleToday` void return compile error. | Verify on phone via live `flutter run` |
| 15 Dec 2026 | Simplified `DailyBonusCard` to `Start` + `Done` only; added customizable Exercise Timer (for holds & optional rep countdown with auto-complete at 00:00) and customizable Rest Duration (`0s–300s` + `-10s/+10s`/`Edit rest` & clearer `Next set` button) in `WorkoutSessionController`/`WorkoutSessionScreen` & `LocalStore`. | Hot Restart & verify on phone |
| 15 Dec 2026 | Redesigned `WorkoutSessionScreen` top section with edge-to-edge full-screen hero exercise carousel (`_FullBleedExerciseHero`, floating translucent controls/progress bar, smooth bottom gradient blend, and pinch-to-zoom fullscreen viewer) while keeping the existing lower reps/start/rest UI flow. | Verify live on phone |

> Har session ke baad is table me ek line add karo, taaki koi bhi AI sahi jagah se shuru kar sake.

---

## 13. Reserved (side me rakhe) ideas

1. **Running area-cover leaderboard:** map par territory, Top 5, hyperlocal competition, weekly reset. V3 ke challenge se jud sakta hai.
2. **Gym management app (owners ke liye):** QR attendance, fee reminder, churn alert. Income ke liye achha B2B option.
3. **Rent Deposit Protector:** move-in/out photo evidence, checklist, deadline reminder, legal notice draft.
4. **Scam Check + One-Tap Report Helper:** offline detector, 1930/cybercrime portal steps.
5. **Lazy-buster ideas:** Stairs War, Paidal Mission, Paani Piyo Pod, Jhaadu-Pocha Squad.

---

## 14. Kaam rukne se kaise bachayein

1. **Yeh file single source of truth rakho.** Har baat yahin update ho.
2. **Naye chat/AI me pehle yeh file paste karo**, phir sawal pucho.
3. **Chhote tasks:** ek baar me ek feature (jaise "sirf rest timer").
4. **Code ke saath file rakho:** GitHub repo me `PROJECT_CONTEXT.md` (Claude Code/Cursor jaise tools use karo to repo ka context khud padhte hain).
5. **Decision log:** jo bhi tay ho, Section 12 me date ke saath likho.
6. **Atakne par:** error ka poora message + jo file badli wo AI ko do.
7. **Validation ko mat chhodo.** Code se pehle logon se baat.

---

## 15. Ready prompt (copy-paste karo)

```
Tum meri help karo ek Flutter home-workout app banane me.
Neeche poora project context hai. Isse padho aur Section 12 ke "Next step" se shuru karo.
Main Flutter beginner hoon. Hinglish me, chhote steps me samjhao, aur ek baar me ek hi task do.
Koi number ya fact invent mat karna. Jo pakka nahi, "andaaza" likhna.

[yahan poori PROJECT_CONTEXT.md paste karo]
```

---

## 16. Naam (branding) status

- **Working name:** CoreUp (temporary). Final naam baad me badlega.
- **CoreUp ka availability check abhi NAHI hua.** Play Store, App Store, domain, Instagram handle, IP India trademark search baad me dekhna hai.
- **Naam jo check karke conflict mila (mat lo):** RepBuddy, RepPal, RepBase, FairFit/Fair Fitness, Repzo, Fitzeno (Fitzen se bahut close).
- **Naam ideas jo abhi unchecked/low-conflict dikhe:** Homerise, Homezo, Movenest (medium risk), Flexbloom (medium risk).
- **Naam rules:** English-style, bolne me aasan, pressure wale shabd nahi (beast, burn, transform), "Nest" wale naam me brand conflict ka risk.

### Naam badalna aasan rakhne ke liye (technical)
1. App ka display naam code me **ek hi jagah** rakho (Flutter me ek constant file `app_constants.dart`).
2. **Play Store par publish karne se pehle naam final karo.** Android ka `applicationId` (package name) publish ke baad badla nahi ja sakta. Isliye abhi koi neutral id rakho (jaise `com.yourname.homeworkout`) ya publish se pehle final naam wali id banao.
3. Logo, domain aur social handle me paisa tab lagao jab naam final ho.
4. Strings ko localization files (ARB) me rakho, taaki naam ek jagah se badal jaye.
