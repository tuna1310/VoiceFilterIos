import SwiftUI

public struct ChallengeView: View {
    @EnvironmentObject private var settings: SettingsRepository
    @EnvironmentObject private var purchaseRepo: PurchaseRepository
    @StateObject private var viewModel = ChallengeViewModel()

    public let subject: Subject
    public let difficulty: DifficultyLevel
    public let gameMode: GameModeType
    public let words: [WordItem]
    public let onBack: () -> Void
    public let onGoHome: () -> Void

    public init(
        subject: Subject,
        difficulty: DifficultyLevel,
        gameMode: GameModeType,
        words: [WordItem],
        onBack: @escaping () -> Void,
        onGoHome: @escaping () -> Void
    ) {
        self.subject = subject
        self.difficulty = difficulty
        self.gameMode = gameMode
        self.words = words
        self.onBack = onBack
        self.onGoHome = onGoHome
    }

    public var body: some View {
        let lang = settings.language
        let playingState: PlayingState? = {
            switch viewModel.gameState {
            case .playing(let ps), .paused(let ps): return ps
            default: return nil
            }
        }()
        let previewWord = playingState?.currentWord ?? words.first ?? viewModel.words.first
        let nextWord = playingState?.nextWord ?? (words.count > 1 ? words[1] : (viewModel.words.count > 1 ? viewModel.words[1] : nil))

        ZStack {
            Color.black.ignoresSafeArea()

            // 1. Fullscreen 9:16 Camera Preview (or blue gradient fallback)
            if viewModel.isSessionReady && viewModel.isCameraAvailable {
                CameraPreviewView(previewLayer: viewModel.cameraManager.previewLayer)
                    .ignoresSafeArea()
            } else {
                LinearGradient(
                    colors: [Color(hex: 0x1E3C72), Color(hex: 0x2A5298)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            }

            // Beauty Filter Overlays (Skin & Lips)
            if viewModel.isSkinFilterOn {
                RadialGradient(
                    colors: [Color(hex: 0xFFF3E0).opacity(0.16), .clear],
                    center: .center,
                    startRadius: 20,
                    endRadius: 360
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }
            if viewModel.isLipsFilterOn {
                LinearGradient(
                    colors: [.clear, Color(hex: 0xFF4081).opacity(0.10), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }

            // 2. Shared AR 3D Isometric Runway + Cube Fox + Word Gates
            IsometricFilterCanvas(
                currentWord: previewWord,
                nextWord: nextWord,
                gateProgress: playingState?.gateProgress ?? 0.32,
                isRunning: viewModel.isRecording,
                isGateSuccess: playingState?.isGateSuccess == true,
                isGateFailure: playingState?.isGateSuccess == false
            )
            .ignoresSafeArea()
            .modifier(ChallengeShakeEffect(animatableData: viewModel.triggerErrorShake ? 1 : 0))

            // 3. Confetti celebration
            if viewModel.showConfetti {
                ConfettiView()
                    .ignoresSafeArea()
            }

            // 4. Main HUD & Controls
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 10) {
                    // Top-Left Back Button
                    Button(action: {
                        viewModel.stopAndCancel()
                        viewModel.stopAll()
                        onBack()
                    }) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Circle())
                    }

                    // Top HUD Pill (Brand • Mode • Lives • Score • Combo)
                    HStack(spacing: 8) {
                        Image(systemName: "waveform")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(AppTheme.neonGreen)

                        Text("Voice Filter")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundColor(.white)

                        if let ps = playingState {
                            if gameMode == .voiceRunner {
                                HStack(spacing: 2) {
                                    ForEach(0..<ps.maxLives, id: \.self) { idx in
                                        Image(systemName: "heart.fill")
                                            .font(.system(size: 12))
                                            .foregroundColor(idx < ps.livesRemaining ? Color(hex: 0xFF2A6D) : .white.opacity(0.25))
                                    }
                                }
                            }

                            if ps.score > 0 {
                                Text("\(ps.score) pts")
                                    .font(.system(size: 12, weight: .black))
                                    .foregroundColor(Color(hex: 0xFFD700))
                            }

                            if ps.combo > 1 {
                                Text("x\(ps.combo)")
                                    .font(.system(size: 11, weight: .black))
                                    .foregroundColor(.orange)
                            }
                        } else {
                            Text("• \(gameMode.localizedTitle(lang))")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(AppTheme.neonCyan)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.58))
                    .cornerRadius(16)

                    Spacer()

                    // Right Vertical Toolbar (Flip, Flash, Skin, Lips, SFX, BGM, Pause)
                    VStack(spacing: 12) {
                        ChallengeToolButton(icon: "arrow.triangle.2.circlepath.camera.fill", label: "Flip", isActive: false) {
                            viewModel.toggleCameraFacing()
                        }
                        ChallengeToolButton(icon: viewModel.isFlashOn ? "bolt.fill" : "bolt.slash.fill", label: "Flash", isActive: viewModel.isFlashOn) {
                            viewModel.toggleFlash()
                        }
                        ChallengeToolButton(icon: "sparkles", label: "Skin", isActive: viewModel.isSkinFilterOn) {
                            viewModel.toggleSkinFilter()
                        }
                        ChallengeToolButton(icon: "mouth.fill", label: "Lips", isActive: viewModel.isLipsFilterOn) {
                            viewModel.toggleLipsFilter()
                        }
                        ChallengeToolButton(icon: viewModel.isSfxEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill", label: "SFX", isActive: viewModel.isSfxEnabled) {
                            viewModel.toggleSfx()
                        }
                        ChallengeToolButton(icon: viewModel.isBgmEnabled ? "music.note" : "music.note.list", label: "BGM", isActive: viewModel.isBgmEnabled) {
                            viewModel.toggleBgm()
                        }
                        if viewModel.isRecording {
                            ChallengeToolButton(icon: "pause.fill", label: "Pause", isActive: false) {
                                viewModel.pauseGame()
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)

                // Celebration / Miss Banner
                if let banner = viewModel.bannerText {
                    Text(banner)
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundColor(viewModel.bannerIsMiss ? .white : .black)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(viewModel.bannerIsMiss ? AppTheme.errorRed : AppTheme.neonGreen)
                        .cornerRadius(20)
                        .padding(.top, 8)
                }

                Spacer()

                // Mode-Specific Cards
                if gameMode == .tongueTwister, let cw = previewWord {
                    TongueTwisterCard(
                        sentence: cw.word,
                        highlightedIndices: viewModel.highlightedWordIndices,
                        phonetic: cw.phonetic,
                        tip: cw.tip,
                        fluencyPercent: viewModel.tongueTwisterFluency,
                        isError: viewModel.triggerErrorShake
                    )
                    .padding(.bottom, 10)
                } else if gameMode == .categoryRush {
                    CategoryRushCard(
                        subjectTitle: subject.localizedTitle(lang),
                        elapsedSeconds: playingState?.elapsedSeconds ?? 0,
                        uniqueWordsCount: viewModel.uniqueWordsCount,
                        currentPrompt: previewWord?.word
                    )
                    .padding(.bottom, 10)
                }

                // Live Speech Transcript Pill / Tap-to-start Prompt
                if viewModel.isRecording && !viewModel.liveSpeechTranscript.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.neonGreen)
                        Text("Heard: \"\(viewModel.liveSpeechTranscript)\"")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.66))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(AppTheme.neonCyan.opacity(0.6), lineWidth: 1))
                    .padding(.bottom, 10)
                } else if !viewModel.isRecording && !viewModel.isCompositingVideo {
                    Text(L10n.t("Tap record to start", vi: "Chạm nút quay để bắt đầu", lang: lang))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.62))
                        .clipShape(Capsule())
                        .padding(.bottom, 10)
                }

                // Duration Selector (15s | 60s | 10m)
                if gameMode != .categoryRush {
                    HStack(spacing: 28) {
                        durationOption(seconds: 15, label: "15s")
                        durationOption(seconds: 60, label: "60s")
                        durationOption(seconds: 600, label: "10m")
                    }
                    .padding(.bottom, 12)
                }

                // Record Button (White Circle -> Stop Square inside #2F80ED Progress Ring)
                let progress: Double = {
                    guard let ps = playingState, ps.maxDurationSeconds > 0 else { return 0 }
                    return min(max(Double(ps.elapsedSeconds) / Double(ps.maxDurationSeconds), 0), 1)
                }()

                Button(action: { viewModel.handleRecordButtonTap() }) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.35), lineWidth: 5)
                            .frame(width: 86, height: 86)

                        if viewModel.isRecording {
                            Circle()
                                .trim(from: 0, to: progress)
                                .stroke(AppTheme.primaryBlue, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                                .frame(width: 86, height: 86)
                                .animation(.linear(duration: 0.08), value: progress)

                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.white)
                                .frame(width: 32, height: 32)
                        } else {
                            Circle()
                                .fill(Color.white)
                                .frame(width: 68, height: 68)
                        }
                    }
                }
                .disabled(viewModel.isCompositingVideo)
                .padding(.bottom, 8)

                // Watermark (Bottom-Right, hidden for Premium)
                if !purchaseRepo.isPremium {
                    HStack {
                        Spacer()
                        Text("Voice Filter: Speak Challenge")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white.opacity(0.78))
                            .shadow(color: .black.opacity(0.6), radius: 2, x: 0, y: 1)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                } else {
                    Spacer().frame(height: 12)
                }
            }

            // 5. Countdown 3-2-1 Overlay
            if case .countdown(let sec) = viewModel.gameState {
                CountdownBannerView(count: sec)
            }

            // 6. Pause Modal
            if case .paused = viewModel.gameState {
                ZStack {
                    Color.black.opacity(0.70).ignoresSafeArea()
                    VStack(spacing: 16) {
                        Text(L10n.t("Challenge Paused", vi: "Tạm Dừng", lang: lang))
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)

                        Button(action: { viewModel.resumeGame() }) {
                            Text(L10n.t("Resume", vi: "Tiếp Tục", lang: lang))
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(AppTheme.primaryBlue)
                                .cornerRadius(24)
                        }

                        Button(action: {
                            viewModel.stopAndCancel()
                            viewModel.stopAll()
                            onBack()
                        }) {
                            Text(L10n.t("Quit", vi: "Thoát", lang: lang))
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(AppTheme.levelExpert)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(AppTheme.tabExpertBg)
                                .cornerRadius(24)
                        }
                    }
                    .padding(24)
                    .background(AppTheme.surfaceWhite)
                    .cornerRadius(24)
                    .padding(.horizontal, 36)
                }
            }

            // 7. Rendering MP4 Overlay
            if viewModel.isCompositingVideo {
                ZStack {
                    Color.black.opacity(0.76).ignoresSafeArea()
                    VStack(spacing: 14) {
                        ProgressView()
                            .tint(AppTheme.neonCyan)
                            .scaleEffect(1.5)
                        Text(L10n.t("Rendering challenge video...", vi: "Đang kết xuất video AR...", lang: lang))
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .padding(28)
                    .background(Color(hex: 0x1E293B))
                    .cornerRadius(22)
                }
            }
        }
        .onAppear {
            viewModel.configure(subject: subject, difficulty: difficulty, gameMode: gameMode, words: words)
        }
        .onDisappear {
            viewModel.stopAll()
        }
        .fullScreenCover(isPresented: $viewModel.showResultScreen) {
            if let url = viewModel.recordedVideoURL {
                ResultView(
                    result: viewModel.lastGameResult ?? viewModel.stateMachine.buildCurrentResult(),
                    subject: subject,
                    difficulty: difficulty,
                    gameMode: gameMode,
                    videoURL: url,
                    onPlayAgain: {
                        viewModel.showResultScreen = false
                        viewModel.resetForReplay()
                    },
                    onGoHome: {
                        viewModel.showResultScreen = false
                        viewModel.stopAndCancel()
                        viewModel.stopAll()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            onGoHome()
                        }
                    }
                )
            }
        }
    }

    private func durationOption(seconds: Int, label: String) -> some View {
        let isSelected = viewModel.selectedDurationSeconds == seconds
        return Button(action: { viewModel.selectDuration(seconds) }) {
            VStack(spacing: 4) {
                Circle()
                    .fill(isSelected ? Color.white : Color.clear)
                    .frame(width: 6, height: 6)
                Text(label)
                    .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                    .foregroundColor(isSelected ? .white : .white.opacity(0.70))
                    .shadow(color: .black.opacity(0.6), radius: 2)
            }
        }
        .disabled(viewModel.isRecording)
    }
}

private struct ChallengeToolButton: View {
    let icon: String
    let label: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(isActive ? AppTheme.neonGreen : .white)
                    .frame(width: 40, height: 40)
                    .background(isActive ? AppTheme.primaryBlue.opacity(0.85) : Color.black.opacity(0.45))
                    .clipShape(Circle())

                Text(label)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.8), radius: 2)
            }
        }
    }
}

public struct ChallengeShakeEffect: GeometryEffect {
    public var amount: CGFloat = 8
    public var shakesPerUnit = 3
    public var animatableData: CGFloat

    public func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(animatableData * .pi * CGFloat(shakesPerUnit)), y: 0))
    }
}
