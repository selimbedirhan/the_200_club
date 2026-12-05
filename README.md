# The 200 Club — iOS Application

A native, offline-first iPhone progression trainer guiding users from 0 to 200 strict push-ups using a deterministic 40-level training system.

---

## Architecture Overview

The codebase separates presentation, pure domain logic, data persistence, program definitions, and OS services so every rule is independently testable and future exercises can be added cleanly.

```
The200Club/
├── App/                  App entry point, AppCoordinator, MainTabView
├── Program/              Bundled JSON database (pushup200_program.json) + Codable models + ProgramLoader
├── Core/
│   ├── Domain/           Pure deterministic algorithms (zero SwiftUI/SwiftData dependencies)
│   └── Utilities/        StringCodingKey, AccessibilityID
├── Data/
│   ├── Persistence/      SwiftData @Model schema (append-only logs + UserProfile + AppSettings)
│   └── Repositories/     Query & mutation boundaries over ModelContext
├── Services/
│   ├── Scheduling/       WorkoutSchedulingService (cycle state, week templates, recovery expiry)
│   └── Notifications/    NotificationService (UserNotifications + smart suppression)
├── DesignSystem/
│   ├── Theme/            AppColorTheme protocol, PushUpTheme (dark/light), ThemeEnvironment
│   ├── Tokens/           Spacing (4pt grid), Typography, CornerRadius, Elevation, AnimationTokens
│   └── Components/       Reusable SwiftUI views + ConfettiView + MilestoneView
├── Localization/         Strings.swift + Localizable.xcstrings (English + Turkish)
└── Features/             Onboarding, Home, Workout/Readiness, Test, Calendar, Progress, Profile, Settings
```

---

## Key Concepts

### 1. Program & Progression System
- **Source of Truth:** `The200Club/Program/Resources/pushup200_program.json` (40 levels, 6 phases, 200 sessions, 16 exercises, 3 warm-ups, 17 adaptive rules).
- **Level Mapping:** `current_level = min(40, floor(current_max / 5) + 1)`. Every level targets the next 5-rep milestone (`5, 10, ..., 200`).
- **Adaptive Engine (`Core/Domain/AdaptiveEngine.swift`):** Evaluates rules `R01`–`R17` in strict precedence order. Safety rules (`R01`–`R05`) override performance/advancement rules.
- **Confirmed Advancement (`R17`):** Advancing requires two valid confirming tests meeting the target milestone, minimum inter-test spacing, completion ratio, pain, fatigue, recovery, and RPE criteria.
- **Manual Testing:** Users can trigger `Test My Max` anytime; `TestScheduler` surfaces safety/rest guidance without blocking manual testing.

### 2. Offline-First & Append-Only Persistence
- Configured via `DataContainer` (`SwiftData`). No account, login, or network connection is required.
- `WorkoutLog`, `TestResultLog`, `CheckInLog`, and `LevelChangeLog` are append-only historical records carrying `programVersion` for traceability.

### 3. Adding Future Exercises (e.g., 200 Squats, 200 Pull-Ups)
1. Add a new versioned program JSON in `Program/Resources/` conforming to `ProgramDefinition` (or parameterized by exercise identifier).
2. Add a new `AppColorTheme` implementation in `DesignSystem/Theme/AppTheme.swift` and register it in `ThemeRegistry`.
3. Add localized strings in `Localization/Strings.swift` and `Localizable.xcstrings`.
4. Core domain calculators (`LevelCalculator`, `RepCalculator`, `AdaptiveEngine`, `WorkoutMaterializer`, `StreakCalculator`, `StatisticsCalculator`), repositories, design components, and navigation remain reusable without rewriting core logic.

### 4. Localization & Accessibility
- **Languages:** English (`en`) and Turkish (`tr`) managed via Xcode String Catalog (`Localizable.xcstrings`) and type-safe `Strings` properties.
- **Accessibility:** Supports Dynamic Type, VoiceOver labels/traits, UI test identifiers (`AccessibilityID`), and `accessibilityReduceMotion` across animations and milestone confetti.

---

## Opening & Running Tests in Xcode

1. Open `The200Club.xcodeproj` in Xcode 15 or newer (iOS 17.0+ deployment target).
2. Select the `The200Club` scheme and an iPhone Simulator.
3. Run the app (`Cmd+R`) or execute the unit and UI test suites (`Cmd+U`).
   - `The200ClubTests`: Domain calculators, all 17 adaptive rules, and full 40-level / 200-session JSON decoding & materialization tests.
   - `The200ClubUITests`: Onboarding, Workout, Manual Max Test, Calendar, Profile, and Settings flows using `--uitesting-inmemory`.
