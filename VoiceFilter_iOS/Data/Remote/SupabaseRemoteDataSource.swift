import Foundation

public struct RemoteContentPayload {
    public let version: Int
    public let words: [WordItem]
}

public final class SupabaseRemoteDataSource {
    private let baseURL: String
    private let anonKey: String
    private let session: URLSession

    public init(
        baseURL: String = AppConfiguration.supabaseURL,
        anonKey: String = AppConfiguration.supabaseAnonKey,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        self.anonKey = anonKey.trimmingCharacters(in: .whitespacesAndNewlines)
        self.session = session
    }

    public var isConfigured: Bool {
        !baseURL.isEmpty &&
        !anonKey.isEmpty &&
        !baseURL.contains("your-project.supabase.co") &&
        !anonKey.contains("placeholder-key") &&
        baseURL.hasPrefix("http")
    }

    public func fetchRemoteVersion(completion: @escaping (Int?) -> Void) {
        guard isConfigured,
              let url = URL(string: "\(baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")))/rest/v1/content_versions?key=eq.content&select=version&limit=1") else {
            completion(nil)
            return
        }

        performGET(url: url) { data in
            guard let data = data,
                  let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
                  let first = arr.first,
                  let ver = first["version"] as? Int else {
                completion(nil)
                return
            }
            completion(ver)
        }
    }

    public func fetchRemoteContent(localVersion: Int, completion: @escaping (Result<RemoteContentPayload?, Error>) -> Void) {
        guard isConfigured else {
            completion(.failure(RemoteSyncError.notConfigured))
            return
        }

        fetchRemoteVersion { [weak self] remoteVersion in
            guard let self = self else { return }
            if let remoteVer = remoteVersion, remoteVer <= localVersion {
                completion(.success(nil))
                return
            }

            let trimmedBase = self.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            guard let wordsURL = URL(string: "\(trimmedBase)/rest/v1/words?select=*") else {
                completion(.failure(RemoteSyncError.invalidURL))
                return
            }

            self.performGET(url: wordsURL) { wordsData in
                guard let wordsData = wordsData else {
                    completion(.failure(RemoteSyncError.networkFailure))
                    return
                }
                do {
                    var combined = try JSONDecoder().decode([WordItem].self, from: wordsData)

                    if let ttURL = URL(string: "\(trimmedBase)/rest/v1/tongue_twisters?select=*") {
                        self.performGET(url: ttURL) { ttData in
                            if let ttData = ttData, let twisters = try? JSONDecoder().decode([WordItem].self, from: ttData) {
                                combined.append(contentsOf: twisters)
                            }
                            completion(.success(RemoteContentPayload(version: remoteVersion ?? (localVersion + 1), words: combined)))
                        }
                    } else {
                        completion(.success(RemoteContentPayload(version: remoteVersion ?? (localVersion + 1), words: combined)))
                    }
                } catch {
                    completion(.failure(error))
                }
            }
        }
    }

    private func performGET(url: URL, completion: @escaping (Data?) -> Void) {
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = 10.0
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")

        session.dataTask(with: req) { data, response, error in
            guard error == nil,
                  let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let data = data else {
                completion(nil)
                return
            }
            completion(data)
        }.resume()
    }
}

public enum RemoteSyncError: LocalizedError {
    case notConfigured
    case invalidURL
    case networkFailure

    public var errorDescription: String? {
        switch self {
        case .notConfigured: return "Supabase URL and API Key are not configured."
        case .invalidURL: return "Invalid Supabase REST endpoint."
        case .networkFailure: return "Unable to reach Supabase server."
        }
    }
}
