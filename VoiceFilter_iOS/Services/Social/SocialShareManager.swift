import Foundation
import UIKit
import Photos

public final class SocialShareManager {
    public static let shared = SocialShareManager()

    private init() {}

    public var isInstagramInstalled: Bool {
        guard let url = URL(string: "instagram-stories://share") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    public var isTikTokInstalled: Bool {
        ["snssdk1233://", "snssdk1180://", "tiktoksharesdk://"].contains { scheme in
            guard let url = URL(string: scheme) else { return false }
            return UIApplication.shared.canOpenURL(url)
        }
    }

    public var isFacebookInstalled: Bool {
        guard let url = URL(string: "facebook-stories://share") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    public func shareToInstagramStories(videoURL: URL, completion: @escaping (Bool, String?) -> Void) {
        guard isInstagramInstalled else {
            completion(false, "Instagram is not installed on this device.")
            return
        }
        guard let videoData = try? Data(contentsOf: videoURL) else {
            completion(false, "Unable to read video file.")
            return
        }

        let pasteboardItems: [String: Any] = [
            "com.instagram.sharedSticker.backgroundVideo": videoData
        ]
        let options: [UIPasteboard.OptionsKey: Any] = [
            .expirationDate: Date().addingTimeInterval(300)
        ]
        UIPasteboard.general.setItems([pasteboardItems], options: options)

        let bundleId = Bundle.main.bundleIdentifier ?? "com.voicefilter.speakchallenge"
        guard let shareURL = URL(string: "instagram-stories://share?source_application=\(bundleId)") else {
            completion(false, "Failed to build Instagram share URL.")
            return
        }
        UIApplication.shared.open(shareURL, options: [:]) { ok in
            completion(ok, ok ? nil : "Unable to open Instagram Stories.")
        }
    }

    public func shareToTikTok(videoURL: URL, completion: @escaping (Bool, String?) -> Void) {
        guard isTikTokInstalled else {
            completion(false, "TikTok is not installed on this device.")
            return
        }

        PhotoLibraryExporter.shared.saveVideoToAlbum(fileURL: videoURL) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    for scheme in ["snssdk1233://", "snssdk1180://", "tiktoksharesdk://"] {
                        if let url = URL(string: scheme), UIApplication.shared.canOpenURL(url) {
                            UIApplication.shared.open(url, options: [:]) { ok in
                                completion(ok, ok ? nil : "Unable to launch TikTok.")
                            }
                            return
                        }
                    }
                    completion(false, "TikTok URL scheme unavailable.")
                case .failure(let err):
                    completion(false, "Photos permission required for TikTok import: \(err.localizedDescription)")
                }
            }
        }
    }

    public func shareToFacebookStories(videoURL: URL, completion: @escaping (Bool, String?) -> Void) {
        guard isFacebookInstalled else {
            completion(false, "Facebook is not installed on this device.")
            return
        }
        guard let videoData = try? Data(contentsOf: videoURL) else {
            completion(false, "Unable to read video file.")
            return
        }

        let pasteboardItems: [String: Any] = [
            "com.facebook.sharedSticker.backgroundVideo": videoData
        ]
        let options: [UIPasteboard.OptionsKey: Any] = [
            .expirationDate: Date().addingTimeInterval(300)
        ]
        UIPasteboard.general.setItems([pasteboardItems], options: options)

        guard let shareURL = URL(string: "facebook-stories://share") else {
            completion(false, "Failed to build Facebook share URL.")
            return
        }
        UIApplication.shared.open(shareURL, options: [:]) { ok in
            completion(ok, ok ? nil : "Unable to open Facebook Stories.")
        }
    }
}
