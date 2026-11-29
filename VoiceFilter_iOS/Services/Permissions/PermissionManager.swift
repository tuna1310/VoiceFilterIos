import Foundation
import AVFoundation
import Speech
import Photos
import UIKit

public final class PermissionManager: ObservableObject {
    public static let shared = PermissionManager()

    @Published public var cameraStatus: AVAuthorizationStatus = .notDetermined
    @Published public var microphoneStatus: AVAuthorizationStatus = .notDetermined
    @Published public var speechStatus: SFSpeechRecognizerAuthorizationStatus = .notDetermined
    @Published public var photoLibraryStatus: PHAuthorizationStatus = .notDetermined

    public var hasCorePermissions: Bool {
        isCameraAuthorized && isMicrophoneAuthorized && isSpeechAuthorized
    }

    /// Microphone & Speech are mandatory to play; Camera is optional (gradient fallback supported).
    public var hasMinimumPlayablePermissions: Bool {
        isMicrophoneAuthorized && isSpeechAuthorized
    }

    public var isCameraAuthorized: Bool {
        cameraStatus == .authorized
    }

    public var isMicrophoneAuthorized: Bool {
        microphoneStatus == .authorized
    }

    public var isSpeechAuthorized: Bool {
        speechStatus == .authorized
    }

    public var isPhotoLibraryAuthorized: Bool {
        photoLibraryStatus == .authorized || photoLibraryStatus == .limited
    }

    private init() {
        checkAllPermissions()
    }

    public func checkAllPermissions() {
        cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
        microphoneStatus = AVCaptureDevice.authorizationStatus(for: .audio)
        speechStatus = SFSpeechRecognizer.authorizationStatus()
        photoLibraryStatus = PHPhotoLibrary.authorizationStatus(for: .addOnly)
    }

    public func requestCameraPermission(completion: @escaping (Bool) -> Void) {
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            DispatchQueue.main.async {
                self?.cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
                completion(granted)
            }
        }
    }

    public func requestMicrophonePermission(completion: @escaping (Bool) -> Void) {
        AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
            DispatchQueue.main.async {
                self?.microphoneStatus = AVCaptureDevice.authorizationStatus(for: .audio)
                completion(granted)
            }
        }
    }

    public func requestSpeechPermission(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                self?.speechStatus = status
                completion(status == .authorized)
            }
        }
    }

    public func requestPhotoLibraryPermission(completion: @escaping (Bool) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            DispatchQueue.main.async {
                self?.photoLibraryStatus = status
                completion(status == .authorized || status == .limited)
            }
        }
    }

    public func requestAllCorePermissions(completion: @escaping (Bool) -> Void) {
        requestMicrophonePermission { [weak self] micOk in
            guard let self = self else { return }
            self.requestSpeechPermission { speechOk in
                self.requestCameraPermission { camOk in
                    DispatchQueue.main.async {
                        self.checkAllPermissions()
                        completion(micOk && speechOk && camOk)
                    }
                }
            }
        }
    }

    public func openAppSettings() {
        guard let settingsURL = URL(string: UIApplication.openSettingsURLString),
              UIApplication.shared.canOpenURL(settingsURL) else { return }
        UIApplication.shared.open(settingsURL)
    }
}
