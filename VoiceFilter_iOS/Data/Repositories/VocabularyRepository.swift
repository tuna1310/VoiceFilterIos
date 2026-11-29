import Foundation
import Combine

public final class VocabularyRepository: ObservableObject, WordRepositoryProtocol {
    public static let shared = VocabularyRepository()

    @Published public private(set) var allWords: [WordItem] = []
    @Published public private(set) var isLoaded: Bool = false
    @Published public private(set) var isSyncing: Bool = false
    @Published public private(set) var lastSyncDate: Date? = nil
    @Published public private(set) var syncErrorMessage: String? = nil
    @Published public private(set) var contentVersion: Int = 1

    private let remoteDataSource: SupabaseRemoteDataSource
    private let lastSyncKey = "voicefilter_last_remote_sync_date"
    private let contentVersionKey = "voicefilter_content_version"
    private let cacheDirectory: URL

    private var cacheFileURL: URL {
        cacheDirectory.appendingPathComponent("words_cached.json")
    }

    public init(
        remoteDataSource: SupabaseRemoteDataSource = SupabaseRemoteDataSource(),
        cacheDirectory: URL? = nil,
        autoSync: Bool = true
    ) {
        self.remoteDataSource = remoteDataSource
        let dir = cacheDirectory ?? {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            return appSupport.appendingPathComponent("VoiceFilter_Cache", isDirectory: true)
        }()
        self.cacheDirectory = dir
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let storedVer = UserDefaults.standard.integer(forKey: contentVersionKey)
        self.contentVersion = storedVer > 0 ? storedVer : 1
        loadLastSyncDate()
        loadWords()

        if autoSync {
            syncRemoteVocabulary(completion: nil)
        }
    }

    public func loadWords() {
        if FileManager.default.fileExists(atPath: cacheFileURL.path),
           let cachedData = try? Data(contentsOf: cacheFileURL),
           let items = try? JSONDecoder().decode([WordItem].self, from: cachedData),
           !items.isEmpty {
            updateWords(items)
            return
        }

        if let fileURL = locateSeedWordsURL(),
           let data = try? Data(contentsOf: fileURL),
           let items = try? JSONDecoder().decode([WordItem].self, from: data),
           !items.isEmpty {
            updateWords(items)
            return
        }
    }

    private func updateWords(_ items: [WordItem]) {
        if Thread.isMainThread {
            self.allWords = items
            self.isLoaded = true
        } else {
            DispatchQueue.main.async {
                self.allWords = items
                self.isLoaded = true
            }
        }
    }

    private func locateSeedWordsURL() -> URL? {
        if let url = Bundle.main.url(forResource: "words", withExtension: "json") { return url }
        if let url = Bundle.main.url(forResource: "words", withExtension: "json", subdirectory: "SeedData") { return url }
        let bundle = Bundle(for: VocabularyRepository.self)
        if let url = bundle.url(forResource: "words", withExtension: "json") { return url }
        if let url = bundle.url(forResource: "words", withExtension: "json", subdirectory: "SeedData") { return url }

        let cwd = FileManager.default.currentDirectoryPath
        let candidates = [
            "\(cwd)/VoiceFilter_iOS/Resources/SeedData/words.json",
            "\(cwd)/Resources/SeedData/words.json"
        ]
        for path in candidates where FileManager.default.fileExists(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        return nil
    }

    public func syncRemoteVocabulary(completion: ((Bool, String?) -> Void)? = nil) {
        guard remoteDataSource.isConfigured else {
            completion?(false, RemoteSyncError.notConfigured.localizedDescription)
            return
        }

        DispatchQueue.main.async {
            self.isSyncing = true
            self.syncErrorMessage = nil
        }

        remoteDataSource.fetchRemoteContent(localVersion: contentVersion) { [weak self] result in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.isSyncing = false
                switch result {
                case .success(let payload):
                    guard let payload = payload, !payload.words.isEmpty else {
                        completion?(true, nil)
                        return
                    }
                    if let encoded = try? JSONEncoder().encode(payload.words) {
                        try? encoded.write(to: self.cacheFileURL, options: .atomic)
                    }
                    self.allWords = payload.words
                    self.contentVersion = payload.version
                    self.lastSyncDate = Date()
                    UserDefaults.standard.set(payload.version, forKey: self.contentVersionKey)
                    UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: self.lastSyncKey)
                    completion?(true, nil)

                case .failure(let error):
                    self.syncErrorMessage = error.localizedDescription
                    completion?(false, error.localizedDescription)
                }
            }
        }
    }

    private func loadLastSyncDate() {
        let ts = UserDefaults.standard.double(forKey: lastSyncKey)
        if ts > 0 {
            lastSyncDate = Date(timeIntervalSince1970: ts)
        }
    }

    public func getWords(for subject: Subject, difficulty: DifficultyLevel? = nil, gameMode: GameModeType? = nil) -> [WordItem] {
        if gameMode == .tongueTwister {
            return getTongueTwisters(difficulty: difficulty)
        }

        let subjectFiltered = allWords.filter { item in
            let matchSubject = item.subject.lowercased() == subject.rawValue.lowercased()
            let matchDifficulty = (difficulty == nil) || (item.level == difficulty)
            let matchMode = (gameMode == nil) || (gameMode == .categoryRush) || (item.gameMode == gameMode)
            return matchSubject && matchDifficulty && matchMode
        }

        if gameMode == .voiceRunner, let level = difficulty {
            let cfg = DifficultyConfig.forLevel(level)
            let lengthFiltered = subjectFiltered.filter {
                $0.word.count >= cfg.minWordLength && $0.word.count <= cfg.maxWordLength
            }
            if !lengthFiltered.isEmpty {
                return lengthFiltered
            }
        }

        if !subjectFiltered.isEmpty {
            return subjectFiltered
        }

        return allWords.filter { $0.subject.lowercased() == subject.rawValue.lowercased() }
    }

    public func getWordsOrdered(
        for subject: Subject,
        difficulty: DifficultyLevel,
        gameMode: GameModeType,
        startingAt wordId: String?
    ) -> [WordItem] {
        var list = getWords(for: subject, difficulty: difficulty, gameMode: gameMode)
        if list.isEmpty && gameMode == .tongueTwister {
            list = fallbackTongueTwisters(for: difficulty)
        }
        guard let requestedId = wordId, !requestedId.isEmpty,
              let idx = list.firstIndex(where: { $0.id == requestedId }) else {
            return list
        }
        return Array(list[idx...]) + Array(list[..<idx])
    }

    public func getTongueTwisters(difficulty: DifficultyLevel? = nil) -> [WordItem] {
        let items = allWords.filter { item in
            let isTT = item.gameMode == .tongueTwister || item.subject.lowercased() == "tongue_twister"
            let matchDiff = (difficulty == nil) || (item.level == difficulty)
            return isTT && matchDiff
        }
        if !items.isEmpty { return items }
        return fallbackTongueTwisters(for: difficulty ?? .basic)
    }

    public func search(query: String) -> [WordItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return allWords }
        return allWords.filter {
            $0.word.lowercased().contains(q) ||
            $0.phonetic.lowercased().contains(q) ||
            $0.tip.lowercased().contains(q)
        }
    }

    private func fallbackTongueTwisters(for level: DifficultyLevel) -> [WordItem] {
        switch level {
        case .basic:
            return [
                WordItem(id: "tt_b1", word: "She sells seashells by the seashore", phonetic: "/ʃiː sɛlz ˈsiːˌʃɛlz baɪ ðə ˈsiːˌʃɔːr/", tip: "Alternate cleanly between S and SH sounds", level: .basic, subject: "tongue_twister", gameMode: .tongueTwister),
                WordItem(id: "tt_b2", word: "Red lorry yellow lorry", phonetic: "/rɛd ˈlɒri ˈjɛloʊ ˈlɒri/", tip: "Keep R and L sounds crisp and distinct", level: .basic, subject: "tongue_twister", gameMode: .tongueTwister)
            ]
        case .medium:
            return [
                WordItem(id: "tt_i1", word: "Peter Piper picked a peck of pickled peppers", phonetic: "/ˈpiːtər ˈpaɪpər pɪkt ə pɛk/", tip: "Aspirate every P sound crisply", level: .medium, subject: "tongue_twister", gameMode: .tongueTwister),
                WordItem(id: "tt_i2", word: "Six slippery snails slid slowly seaward", phonetic: "/sɪks ˈslɪpəri sneɪlz slɪd/", tip: "Keep S and SL flows smooth", level: .medium, subject: "tongue_twister", gameMode: .tongueTwister)
            ]
        case .advanced:
            return [
                WordItem(id: "tt_e1", word: "The thirty three thieves thought that they thrilled the throne", phonetic: "/ðə ˈθɜːti θriː θiːvz/", tip: "Practice voiceless vs voiced TH sounds", level: .advanced, subject: "tongue_twister", gameMode: .tongueTwister),
                WordItem(id: "tt_e2", word: "Selfish shellfish should seldom sell selfish shellfish", phonetic: "/ˈsɛlfɪʃ ˈʃɛlˌfɪʃ/", tip: "Switch rapidly between S and SH", level: .advanced, subject: "tongue_twister", gameMode: .tongueTwister)
            ]
        }
    }
}
