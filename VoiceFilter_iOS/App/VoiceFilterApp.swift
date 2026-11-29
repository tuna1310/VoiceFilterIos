import SwiftUI

@main
struct VoiceFilterApp: App {
    @StateObject private var settings = SettingsRepository.shared
    @StateObject private var vocabRepo = VocabularyRepository.shared
    @StateObject private var videoRepo = VideoRepository.shared
    @StateObject private var bookmarkRepo = BookmarkRepository.shared
    @StateObject private var purchaseRepo = PurchaseRepository.shared

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environmentObject(settings)
                .environmentObject(vocabRepo)
                .environmentObject(videoRepo)
                .environmentObject(bookmarkRepo)
                .environmentObject(purchaseRepo)
                .preferredColorScheme(.light)
        }
    }
}
