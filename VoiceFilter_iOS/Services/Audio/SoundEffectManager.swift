import Foundation
import AVFoundation

public final class SoundEffectManager: ObservableObject {
    public static let shared = SoundEffectManager()

    private var dingPlayer: AVAudioPlayer?
    private var buzzPlayer: AVAudioPlayer?
    private var crashPlayer: AVAudioPlayer?
    private var bgmPlayer: AVAudioPlayer?

    private let settings = SettingsRepository.shared

    public init() {
        preloadAudio()
    }

    public static func locateAudioURL(name: String, ext: String) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: ext) { return url }
        if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Audio") { return url }
        let bundle = Bundle(for: SoundEffectManager.self)
        if let url = bundle.url(forResource: name, withExtension: ext) { return url }
        if let url = bundle.url(forResource: name, withExtension: ext, subdirectory: "Audio") { return url }

        let cwd = FileManager.default.currentDirectoryPath
        let candidates = [
            "\(cwd)/VoiceFilter_iOS/Resources/Audio/\(name).\(ext)",
            "\(cwd)/Resources/Audio/\(name).\(ext)"
        ]
        for path in candidates where FileManager.default.fileExists(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        return nil
    }

    public func preloadAudio() {
        if let dingURL = Self.locateAudioURL(name: "ding", ext: "wav") {
            dingPlayer = try? AVAudioPlayer(contentsOf: dingURL)
            dingPlayer?.prepareToPlay()
        }
        if let buzzURL = Self.locateAudioURL(name: "buzz", ext: "wav") {
            buzzPlayer = try? AVAudioPlayer(contentsOf: buzzURL)
            buzzPlayer?.prepareToPlay()
        }
        if let crashURL = Self.locateAudioURL(name: "crash", ext: "wav") {
            crashPlayer = try? AVAudioPlayer(contentsOf: crashURL)
            crashPlayer?.prepareToPlay()
        }
        if let bgmURL = Self.locateAudioURL(name: "bgm", ext: "wav") {
            bgmPlayer = try? AVAudioPlayer(contentsOf: bgmURL)
            bgmPlayer?.numberOfLoops = -1
            bgmPlayer?.prepareToPlay()
        }
        updateVolumes()
    }

    public func updateVolumes() {
        let sfxVol = settings.isSfxEnabled ? settings.sfxVolume : 0
        let bgmVol = settings.isBgmEnabled ? settings.bgmVolume : 0
        dingPlayer?.volume = sfxVol
        buzzPlayer?.volume = sfxVol
        crashPlayer?.volume = sfxVol
        bgmPlayer?.volume = bgmVol
        if !settings.isBgmEnabled {
            bgmPlayer?.pause()
        }
    }

    public func playSuccess() {
        guard settings.isSfxEnabled, settings.sfxVolume > 0 else { return }
        dingPlayer?.currentTime = 0
        dingPlayer?.volume = settings.sfxVolume
        dingPlayer?.play()
    }

    public func playError() {
        guard settings.isSfxEnabled, settings.sfxVolume > 0 else { return }
        buzzPlayer?.currentTime = 0
        buzzPlayer?.volume = settings.sfxVolume
        buzzPlayer?.play()
    }

    public func playCrash() {
        guard settings.isSfxEnabled, settings.sfxVolume > 0 else { return }
        crashPlayer?.currentTime = 0
        crashPlayer?.volume = settings.sfxVolume
        crashPlayer?.play()
    }

    public func startBGM() {
        guard settings.isBgmEnabled, settings.bgmVolume > 0 else { return }
        bgmPlayer?.volume = settings.bgmVolume
        if bgmPlayer?.isPlaying == false {
            bgmPlayer?.play()
        }
    }

    public func pauseBGM() {
        bgmPlayer?.pause()
    }

    public func stopBGM() {
        bgmPlayer?.stop()
        bgmPlayer?.currentTime = 0
    }
}
