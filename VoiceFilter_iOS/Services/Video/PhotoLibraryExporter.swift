import Foundation
import Photos

public final class PhotoLibraryExporter {
    public static let shared = PhotoLibraryExporter()

    private init() {}

    public func saveVideoToAlbum(fileURL: URL, completion: @escaping (Result<Void, Error>) -> Void) {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            completion(.failure(PhotoExportError.fileNotFound))
            return
        }

        let currentStatus = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if currentStatus == .authorized || currentStatus == .limited {
            performSave(fileURL: fileURL, completion: completion)
        } else if currentStatus == .notDetermined {
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
                if status == .authorized || status == .limited {
                    self?.performSave(fileURL: fileURL, completion: completion)
                } else {
                    DispatchQueue.main.async {
                        completion(.failure(PhotoExportError.permissionDenied))
                    }
                }
            }
        } else {
            completion(.failure(PhotoExportError.permissionDenied))
        }
    }

    private func performSave(fileURL: URL, completion: @escaping (Result<Void, Error>) -> Void) {
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: fileURL)
        }) { success, error in
            DispatchQueue.main.async {
                if success {
                    completion(.success(()))
                } else {
                    completion(.failure(error ?? PhotoExportError.saveFailed))
                }
            }
        }
    }
}

public enum PhotoExportError: LocalizedError {
    case fileNotFound
    case permissionDenied
    case saveFailed

    public var errorDescription: String? {
        switch self {
        case .fileNotFound: return "Video file not found."
        case .permissionDenied: return "Photos library permission is required to save videos."
        case .saveFailed: return "Failed to save video to Photos library."
        }
    }
}
