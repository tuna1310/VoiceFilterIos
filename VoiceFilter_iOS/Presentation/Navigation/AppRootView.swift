import SwiftUI

public enum AppRoute: Equatable {
    case splash
    case onboarding
    case permissions
    case main
    case subjects
    case subjectDetail(subject: Subject, initialLevel: DifficultyLevel)
    case challenge(subject: Subject, difficulty: DifficultyLevel, gameMode: GameModeType, words: [WordItem])
    case settings
}

public struct AppRootView: View {
    @EnvironmentObject private var vocabRepo: VocabularyRepository
    @StateObject private var permissionManager = PermissionManager.shared
    @AppStorage("has_completed_onboarding") private var hasCompletedOnboarding = false

    @State private var currentRoute: AppRoute = .splash
    @State private var selectedTab: BottomNavTab = .home
    @State private var showPremiumModal = false
    @State private var showCameraModeDialog = false

    public init() {}

    public var body: some View {
        ZStack {
            switch currentRoute {
            case .splash:
                SplashView {
                    if !hasCompletedOnboarding {
                        currentRoute = .onboarding
                    } else if !permissionManager.hasMinimumPlayablePermissions {
                        currentRoute = .permissions
                    } else {
                        currentRoute = .main
                    }
                }

            case .onboarding:
                OnboardingView {
                    hasCompletedOnboarding = true
                    if !permissionManager.hasMinimumPlayablePermissions {
                        currentRoute = .permissions
                    } else {
                        currentRoute = .main
                    }
                }

            case .permissions:
                PermissionRequestView {
                    currentRoute = .main
                }

            case .main:
                ZStack {
                    if selectedTab == .home {
                        HomeView(
                            onStartChallenge: { subj, level, mode, wordId in
                                startChallenge(subject: subj, difficulty: level, gameMode: mode, startingWordId: wordId)
                            },
                            onOpenSubjects: { currentRoute = .subjects },
                            onOpenSettings: { currentRoute = .settings },
                            onOpenPremium: { showPremiumModal = true },
                            onSwitchToProfile: { selectedTab = .profile }
                        )
                    } else {
                        ProfileView(
                            onSwitchToHome: { selectedTab = .home },
                            onOpenCamera: { showCameraModeDialog = true },
                            onOpenSubject: { subj in
                                currentRoute = .subjectDetail(subject: subj, initialLevel: .basic)
                            }
                        )
                    }

                    if showCameraModeDialog {
                        DifficultySelectionDialog(
                            onDismiss: { showCameraModeDialog = false },
                            onStart: { level, mode in
                                showCameraModeDialog = false
                                startChallenge(subject: .colors, difficulty: level, gameMode: mode, startingWordId: nil)
                            }
                        )
                    }
                }

            case .subjects:
                SubjectsView(
                    onSelectSubject: { subj, level in
                        currentRoute = .subjectDetail(subject: subj, initialLevel: level)
                    },
                    onBack: { currentRoute = .main }
                )

            case .subjectDetail(let subject, let initialLevel):
                SubjectDetailView(
                    subject: subject,
                    initialDifficulty: initialLevel,
                    onStartChallenge: { subj, diff, mode in
                        startChallenge(subject: subj, difficulty: diff, gameMode: mode, startingWordId: nil)
                    },
                    onBack: { currentRoute = .main }
                )

            case .challenge(let subject, let difficulty, let gameMode, let words):
                ChallengeView(
                    subject: subject,
                    difficulty: difficulty,
                    gameMode: gameMode,
                    words: words,
                    onBack: { currentRoute = .main },
                    onGoHome: {
                        selectedTab = .home
                        currentRoute = .main
                    }
                )

            case .settings:
                SettingsView {
                    currentRoute = .main
                }
            }
        }
        .preferredColorScheme(.light)
        .sheet(isPresented: $showPremiumModal) {
            PremiumView {
                showPremiumModal = false
            }
        }
    }

    private func startChallenge(
        subject: Subject,
        difficulty: DifficultyLevel,
        gameMode: GameModeType,
        startingWordId: String?
    ) {
        let words = vocabRepo.getWordsOrdered(
            for: subject,
            difficulty: difficulty,
            gameMode: gameMode,
            startingAt: startingWordId
        )
        currentRoute = .challenge(subject: subject, difficulty: difficulty, gameMode: gameMode, words: words)
    }
}
