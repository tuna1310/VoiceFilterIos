# Voice Filter: Speak Challenge (iOS) — Redesign & Rebuild Specification

**Date:** 2026-11-29  
**Target Platform:** Native iOS 16.0+ (Swift 5.9, SwiftUI, AVFoundation, Speech.framework, CoreGraphics)  
**Reference Blueprints:** App Store original ("Voice Filter: Speak Challenge" id6739994048) & Android reference (`VoiceFilterAdr`)

---

## 1. Goals & Scope

Rebuild `VoiceFilter_iOS` into a clean, production-structured native iOS application matching the visual design, UX flows, 3 game modes, AR 3D Isometric filter pipeline, local video library, Supabase remote config, and GitHub Actions `.ipa` build pipeline of the original game and Android reference (`VoiceFilterAdr`).

### Key Fixes Over Current `VoiceFilter_iOS`
1. **Clean Project Structure:** Remove conflicting root `Package.swift` and `#if !SWIFT_PACKAGE Bundle.module` hacks; organize code into clean `App / Domain / Data / Services / Presentation / Resources` layers; use `project.yml` (XcodeGen) as single source of truth with synced `VoiceFilter_iOS.xcodeproj`, `Assets.xcassets`, `LaunchScreen.storyboard`, and `supabase/schema.sql`.
2. **Exact Visual & UX Parity:** Light `#F8F9FD` + Primary Blue `#2F80ED` design system, Floating Bottom Navigation Bar (`Home` | `Camera` | `Profile`), 2-column Isometric Gate Feed, `Subjects` (Beginner / Intermediate / Expert tabs + Search), `SubjectDetail` ("Try This Subject"), `DifficultySelectionDialog`, `Profile` (`My Videos` + `Bookmarks`), `Premium` Paywall (`No Watermark`), `Settings` (EN/VI toggle, Sound, Speech Engine, Permissions, Data Safety, Supabase Sync, Credits).
3. **True AR Compositing into Exported MP4:** Shared deterministic `IsometricSceneRenderer` (`CGContext`) powers both live 60 FPS SwiftUI `Canvas` and post-record `AVVideoCompositing` (`1080x1920` H.264 MP4) + `AVMutableAudioMix` (mic + looping BGM + synced `ding`/`buzz`/`crash` SFX).
4. **Full 3 Game Modes & Speech Fixes:**
   - **Voice Runner:** 3 lives, diagonal 3D lime runway, cube fox mascot, wooden word gates with word + IPA, reaction timers (`3.0s / 2.5s / 2.0s`), combo bonus, confetti, error shake.
   - **Tongue Twister:** Word-by-word green highlight card, IPA + tip, pause-based fluency calculation (`>1.5s` penalty, 70% accuracy + 30% fluency).
   - **Category Rush:** 30-second countdown, streaming token splitting to evaluate every spoken word in continuous speech, duplicate prevention.
   - **Speech Reliability:** Fix `AppleSpeechRecognizer` recursive `syncQueue.sync` deadlock risk, handle error `1110` silence limits, seamless 45s/55s restart, and sliding-window token matching.
5. **Localization (EN Default + Live VI Toggle):** All screens localized cleanly via `L10n` backed by `SettingsRepository.language` (`en` default matching `VoiceFilterAdr`, live switchable to `vi`) plus `en.lproj` / `vi.lproj` system strings.
6. **Tests & GitHub Actions IPA:** Complete `VoiceFilter_iOSTests` suite + `.github/workflows/ios.yml` running `xcodegen generate`, `xcodebuild test` on iOS Simulator, `xcodebuild archive` (`iphoneos` Release), and producing `VoiceFilter_iOS-unsigned.ipa` (with optional Apple Developer Certificate signing via GitHub Secrets).

---

## 2. Project Directory Architecture

```text
VoiceFilterIos/
├── .github/workflows/ios.yml
├── docs/superpowers/specs/2026-11-29-voicefilter-ios-redesign.md
├── docs/superpowers/plans/2026-11-29-voicefilter-ios-implementation.md
├── supabase/schema.sql
├── project.yml
├── VoiceFilter_iOS.xcodeproj/
├── VoiceFilter_iOS/
│   ├── App/
│   │   ├── VoiceFilterApp.swift
│   │   ├── AppConfiguration.swift
│   │   ├── Info.plist
│   │   ├── LaunchScreen.storyboard
│   │   └── PrivacyInfo.xcprivacy
│   ├── Domain/
│   │   ├── Models/
│   │   ├── Game/
│   │   ├── Matcher/
│   │   └── Repositories/
│   ├── Data/
│   │   ├── Remote/
│   │   ├── Local/
│   │   └── Repositories/
│   ├── Services/
│   │   ├── Audio/
│   │   ├── Speech/
│   │   ├── Video/
│   │   ├── Permissions/
│   │   └── Social/
│   ├── Presentation/
│   │   ├── Theme/
│   │   ├── Navigation/
│   │   ├── Components/
│   │   ├── Splash/
│   │   ├── Onboarding/
│   │   ├── Home/
│   │   ├── Subjects/
│   │   ├── Challenge/
│   │   ├── Result/
│   │   ├── Profile/
│   │   ├── Premium/
│   │   └── Settings/
│   └── Resources/
│       ├── Assets.xcassets/
│       ├── Audio/
│       ├── SeedData/words.json
│       ├── en.lproj/
│       └── vi.lproj/
└── VoiceFilter_iOSTests/
    ├── PronunciationMatcherTests.swift
    ├── GameStateMachineTests.swift
    ├── EvaluatorsAndDifficultyTests.swift
    ├── VocabularyAndStorageTests.swift
    └── IsometricRendererTests.swift
```

---

## 3. Navigation & Screen Contracts

- **Root Router (`AppRootView` + `AppRoute`):** Replaces broken `dismiss()` calls with explicit navigation state & history stack (`push`/`pop`/`replace`/`switchTab`).
- **Flow:**
  1. `SplashView` → if `!hasCompletedOnboarding` → `OnboardingView` → if `!PermissionManager.hasMinimumSpeechPermission` → `PermissionRequestView` → `MainTabShell(.home)`
  2. `MainTabShell` (`home` / `profile`) with `FloatingBottomNavBar` (Home | Camera -> `DifficultySelectionDialog` | Profile)
  3. `HomeView` → `SubjectsView`, `SettingsView`, `PremiumView` (sheet/modal), `SubjectDetailView`, or directly `ChallengeView` (from Feed card with `wordId` / `level` / `gameMode`)
  4. `SubjectsView` → `SubjectDetailView` → `DifficultySelectionDialog` → `ChallengeView`
  5. `ChallengeView` → `ResultView` → `Retry` (restarts Challenge) | `Save Video` (saves to `LocalVideoStore` + `PHPhotoLibrary`) | `Share` (TikTok / IG Story / Facebook / `UIActivityViewController`) | `Home`

---

## 4. Visual & Gameplay Parity Details

- **Palette (`AppTheme`):**
  - `backgroundLight = #F8F9FD`, `surfaceWhite = #FFFFFF`, `primaryBlue = #2F80ED`, `primaryBlueDark = #1C68C5`
  - `chipInactiveBg = #EBF3FE`, `chipInactiveText = #829AC4`, `textPrimary = #1A1D1F`, `textSecondary = #71767B`
  - `levelBeginner = #29B6F6`, `levelIntermediate = #FFA726`, `levelExpert = #EF5350`
  - `runwayLime = #AEEA00`, `runwayLimeLight = #C6FF00`, `runwayBevel1 = #557A60`, `runwayBevel2 = #37474F`, `characterOrange = #FF6D00`, `gateWood = #C49A6C`, `gateDoorway = #5D4037`
- **DifficultyConfig:**
  - `basic` (Beginner): `3000ms`, length `1...6`, threshold `0.65`, speed `1.0x`
  - `medium` (Intermediate): `2500ms`, length `4...8`, threshold `0.80`, speed `1.25x`
  - `advanced` (Expert): `2000ms`, length `6...15`, threshold `0.90`, speed `1.50x`, strict phonetic+Levenshtein & minimal pair blocking
- **Challenge Camera Controls:**
  - Idle preview before tapping white circular Record button (user can choose `15s`, `60s`, `10m`, toggle `Flip`, `Flash`, `Skin`, `Lips`, `SFX`, `BGM`).
  - Tap Record → check minimum `100 MB` free disk space → `3-2-1` countdown → active recording with `#2F80ED` circular progress ring around white stop square.
  - If Camera permission denied, gracefully display deep blue animated gradient background so gameplay still works.

---

## 5. Verification Strategy

- Automated `XCTest` suite covering Matcher (10-step pipeline + sliding window), State Machine + Timeline, Tongue Twister + Category Rush + DifficultyConfig, 600-word Seed Data + Local Video/Bookmark/Purchase stores, and `IsometricSceneRenderer` non-empty CGImage/CGContext rendering.
- CI (`ios.yml`): `xcodegen generate`, `xcodebuild test` (`iphonesimulator`), `xcodebuild build` (`iphonesimulator`), `xcodebuild archive` (`iphoneos`), and `.ipa` packaging + upload.
