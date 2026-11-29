import Foundation

public enum AppConfiguration {
    public static let appName = "Voice Filter: Speak Challenge"
    public static let appShortName = "Voice Filter"
    public static let appVersion = "1.0.0"
    public static let buildNumber = "1"

    // Default Portrait 9:16 video encoding targets
    public static let videoTargetWidth = 1080
    public static let videoTargetHeight = 1920
    public static let videoFallbackWidth = 720
    public static let videoFallbackHeight = 1280
    public static let videoFPS = 30
    public static let videoBitrate = 8_000_000

    // Audio encoding
    public static let audioSampleRate: Double = 44_100.0
    public static let audioBitrate = 128_000

    // Minimum free disk space required before recording (100 MB)
    public static let minimumFreeDiskBytes: Int64 = 100 * 1024 * 1024

    // Supabase Remote Config (read from Info.plist or environment; safe offline fallback)
    public static var supabaseURL: String {
        if let env = ProcessInfo.processInfo.environment["SUPABASE_URL"], !env.isEmpty {
            return env
        }
        if let plist = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String, !plist.isEmpty {
            return plist
        }
        return "https://your-project.supabase.co"
    }

    public static var supabaseAnonKey: String {
        if let env = ProcessInfo.processInfo.environment["SUPABASE_ANON_KEY"], !env.isEmpty {
            return env
        }
        if let plist = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String, !plist.isEmpty {
            return plist
        }
        return "placeholder-key"
    }
}
