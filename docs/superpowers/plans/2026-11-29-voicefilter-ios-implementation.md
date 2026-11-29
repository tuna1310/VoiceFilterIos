# Voice Filter: Speak Challenge (iOS) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild `VoiceFilter_iOS` into a cleanly structured native iOS 16+ SwiftUI app matching the original game & Android (`VoiceFilterAdr`) UI/UX, AR 3D Isometric MP4 rendering, 3 speech game modes, EN/VI localization, unit tests, and GitHub Actions `.ipa` build.

**Architecture:** Clean Architecture + MVVM (`App / Domain / Data / Services / Presentation / Resources`), driven by `project.yml` (XcodeGen) with a shared `CGContext` `IsometricSceneRenderer` powering both live 60 FPS `SwiftUI Canvas` and post-record `AVVideoCompositing` + `AVMutableAudioMix`.

**Tech Stack:** Swift 5.9, SwiftUI, AVFoundation, Speech.framework, CoreGraphics, Photos, XcodeGen, XCTest, GitHub Actions (`macos-latest`).

**Spec:** `docs/superpowers/specs/2026-11-29-voicefilter-ios-redesign.md`

## Global Constraints

- Minimum iOS deployment target: `16.0`, Swift `5.9`, Portrait `9:16` (`1080x1920`, fallback `720x1280`).
- No third-party CocoaPods/SPM dependencies required — 100% Apple native frameworks so offline builds and CI remain fast and deterministic.
- Single source of truth for project generation: `project.yml` (remove conflicting `Package.swift` and `Bundle.module` hacks; keep `VoiceFilter_iOS.xcodeproj` cleanly synced).
- Original creative assets only (procedural Isometric 3D Fox/Gate/Runway/Icons; no copyrighted faces or car brand logos).
- Default language: English (`en`), with instant runtime switching to Vietnamese (`vi`) via `L10n`.

---

### Task 1: Project Restructuring, XcodeGen Config, Assets & LaunchScreen

**Files:**
- Remove: `Package.swift`, legacy misaligned paths after migration
- Create: `supabase/schema.sql`, `VoiceFilter_iOS/App/LaunchScreen.storyboard`, `VoiceFilter_iOS/Resources/Assets.xcassets/Contents.json`, `VoiceFilter_iOS/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json`, `VoiceFilter_iOS/Resources/Assets.xcassets/AccentColor.colorset/Contents.json`
- Modify: `project.yml`, `VoiceFilter_iOS/App/Info.plist`, `VoiceFilter_iOS/App/AppConfiguration.swift`, `VoiceFilter_iOS/App/VoiceFilterApp.swift`

- [ ] Remove `Package.swift` and clean legacy directory structure into `App / Domain / Data / Services / Presentation / Resources`.
- [ ] Add `LaunchScreen.storyboard`, `Assets.xcassets` (`AppIcon` + `AccentColor`), and sync `supabase/schema.sql` from `VoiceFilterAdr`.
- [ ] Update `project.yml` to declare `VoiceFilter_iOS`, `VoiceFilter_iOSTests`, resources, `LaunchScreen.storyboard`, `Assets.xcassets`, and `VoiceFilter_iOS` shared test/archive scheme.

### Task 2: Domain Models, Phonetic Matcher, DifficultyConfig & Game State Machine

**Files:**
- Create/Move: `VoiceFilter_iOS/Domain/Models/*.swift` (`DifficultyLevel`, `DifficultyConfig`, `GameModeType`, `Subject`, `WordItem`, `RecordedVideo`, `GameModels`)
- Create/Move: `VoiceFilter_iOS/Domain/Matcher/*.swift` (`PhoneticAlgorithms`, `PronunciationMatcher`)
- Create/Move: `VoiceFilter_iOS/Domain/Game/*.swift` (`GameStateMachine`, `TongueTwisterEvaluator`, `CategoryRushEvaluator`, `GameEventTimeline`)
- Create: `VoiceFilter_iOS/Domain/Repositories/RepositoryProtocols.swift`

- [ ] Implement `DifficultyConfig` matching Android (`3.0s / 2.5s / 2.0s`, length `1..6 / 4..8 / 6..15`, thresholds `0.65 / 0.80 / 0.90`, gate speed multipliers `1.0 / 1.25 / 1.5`).
- [ ] Upgrade `PronunciationMatcher` with sliding-window tail matching for continuous speech transcripts while preserving exact, variants, contractions, homophones, minimal pairs, Double Metaphone, Soundex, and Levenshtein.
- [ ] Upgrade `GameStateMachine` to support speed multipliers, per-mode durations, banner messages, and `GateSnapshot` timeline events for accurate MP4 post-rendering.

### Task 3: Data Layer (Local Video Store, Bookmarks, Purchase, Settings, Supabase Sync)

**Files:**
- Create: `VoiceFilter_iOS/Data/Remote/SupabaseRemoteDataSource.swift`
- Create: `VoiceFilter_iOS/Data/Local/LocalVideoStore.swift`
- Create: `VoiceFilter_iOS/Data/Repositories/*.swift` (`VocabularyRepository`, `VideoRepository`, `BookmarkRepository`, `PurchaseRepository`, `SettingsRepository`)

- [ ] Implement `SupabaseRemoteDataSource` checking `content_versions` before fetching `words` and `tongue_twisters`, failing safely offline.
- [ ] Implement `LocalVideoStore` persisting saved MP4 files & thumbnails in `Documents/Videos/` + JSON metadata index for `Profile -> My Videos`.
- [ ] Implement `BookmarkRepository` (subject bookmarks), `PurchaseRepository` (Premium `No Watermark` state + restore), and `SettingsRepository` (`en` default, `sfxEnabled`, `bgmEnabled`, volumes, `preferOnDeviceSpeech`).

### Task 4: Services Layer (Audio, Speech, Camera, Shared Isometric Renderer & Video Compositor)

**Files:**
- Create/Move: `VoiceFilter_iOS/Services/Audio/*.swift` (`AudioSessionManager`, `SoundEffectManager`)
- Create/Move: `VoiceFilter_iOS/Services/Speech/*.swift` (`SpeechRecognizerProtocol`, `AppleSpeechRecognizer`)
- Create/Move: `VoiceFilter_iOS/Services/Video/*.swift` (`CameraManager`, `VideoRecorder`, `IsometricSceneRenderer`, `VideoCompositor`, `PhotoLibraryExporter`)
- Create/Move: `VoiceFilter_iOS/Services/Permissions/PermissionManager.swift`, `VoiceFilter_iOS/Services/Social/SocialShareManager.swift`

- [ ] Fix `AppleSpeechRecognizer` queue safety (async internal helpers, no nested `syncQueue.sync` deadlock) and continuous restart handling.
- [ ] Build pure-Swift `CGContext` `IsometricSceneRenderer` drawing diagonal lime-green runway, F1 stripes, animated cube fox, 3D wooden word gates (+ IPA, success/fail aura, distant next gate), and `IsometricGatePreviewCard`.
- [ ] Implement `IsometricVideoCompositor` (`AVVideoCompositing` custom compositor + `AVMutableAudioMix`) burning beauty tint, live timeline-driven 3D Isometric AR scene, mode overlays, watermark (unless Premium), and final summary card + BGM/SFX mix into `1080x1920` MP4.

### Task 5: Presentation Layer (Theme, L10n EN/VI, Navigation & All 10 Screens)

**Files:**
- Create: `VoiceFilter_iOS/Presentation/Theme/AppTheme.swift`, `VoiceFilter_iOS/Presentation/Theme/L10n.swift`
- Create/Update: `VoiceFilter_iOS/Presentation/Navigation/AppRootView.swift`
- Create: `VoiceFilter_iOS/Presentation/Components/*.swift` (`FloatingBottomNavBar`, `DifficultySelectionDialog`, `IsometricGatePreviewCard`, `IsometricFilterCanvas`, `CameraPreviewView`, `ConfettiView`, `CountdownBannerView`, `WatermarkBadgeView`)
- Create/Update: `SplashView`, `OnboardingView`, `PermissionRequestView`, `HomeView`, `HomeViewModel`, `SubjectsView`, `SubjectDetailView`, `ChallengeView`, `ChallengeViewModel`, `TongueTwisterCard`, `CategoryRushCard`, `ResultView`, `ProfileView`, `ProfileViewModel`, `PremiumView`, `SettingsView`
- Update: `Resources/en.lproj/Localizable.strings`, `Resources/vi.lproj/Localizable.strings`, `Resources/en.lproj/InfoPlist.strings`

- [ ] Implement Light `#F8F9FD` + `#2F80ED` theme, `L10n` live EN/VI switching, and `AppRootView` navigation stack without `dismiss()` bugs.
- [ ] Implement `HomeView` (Hero banner + category chips + 2-col `IsometricGatePreviewCard` feed + `Add New Video`), `FloatingBottomNavBar`, `SubjectsView` (Beginner/Intermediate/Expert tabs + Search), `SubjectDetailView`, `DifficultySelectionDialog`, `ProfileView`, `PremiumView`, `SettingsView`.
- [ ] Implement `ChallengeView` (`15s/60s/10m` selector, white record button with `#2F80ED` progress arc, `Flip/Flash/Skin/Lips/SFX/BGM/Pause` vertical tools, 3-2-1 countdown, `TongueTwisterCard`, `CategoryRushCard`, gradient fallback when camera denied) and `ResultView` (Save to My Videos + Photos, 1-tap TikTok/IG/FB/Share).

### Task 6: Unit Tests, Synced `.xcodeproj` & GitHub Actions `.ipa` Workflow

**Files:**
- Create: `VoiceFilter_iOSTests/PronunciationMatcherTests.swift`, `GameStateMachineTests.swift`, `EvaluatorsAndDifficultyTests.swift`, `VocabularyAndStorageTests.swift`, `IsometricRendererTests.swift`
- Modify: `.github/workflows/ios.yml`, `VoiceFilter_iOS.xcodeproj/project.pbxproj`, `VoiceFilter_iOS.xcodeproj/xcshareddata/xcschemes/VoiceFilter_iOS.xcscheme`

- [ ] Write comprehensive XCTest coverage across all 5 test files.
- [ ] Update `.github/workflows/ios.yml` to run `xcodegen generate`, `xcodebuild test` (`iphonesimulator`), `xcodebuild build`, `xcodebuild archive` (`iphoneos`), and package `VoiceFilter_iOS-unsigned.ipa` (with optional Apple cert signing via GitHub Secrets).
- [ ] Keep `VoiceFilter_iOS.xcodeproj/project.pbxproj` cleanly synced with all new files so opening directly in Xcode works even before running `xcodegen`.
