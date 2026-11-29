import Foundation
import AVFoundation
import UIKit

public final class CameraManager: NSObject {
    public let captureSession = AVCaptureSession()
    public private(set) var previewLayer: AVCaptureVideoPreviewLayer?

    public weak var speechRecognizer: SpeechRecognizerProtocol?
    public var videoRecorder: VideoRecorder?

    private let sessionQueue = DispatchQueue(label: "com.voicefilter.camera.sessionQueue")
    private let videoOutputQueue = DispatchQueue(label: "com.voicefilter.camera.videoOutputQueue", qos: .userInteractive)
    private let audioOutputQueue = DispatchQueue(label: "com.voicefilter.camera.audioOutputQueue", qos: .userInteractive)

    private var videoInput: AVCaptureDeviceInput?
    private var audioInput: AVCaptureDeviceInput?
    private let videoOutput = AVCaptureVideoDataOutput()
    private let audioOutput = AVCaptureAudioDataOutput()

    public private(set) var isSessionRunning = false
    public private(set) var isVideoAvailable = false
    public var currentCameraPosition: AVCaptureDevice.Position = .front
    public var isFlashOn: Bool = false

    public override init() {
        super.init()
    }

    public func setupSession(completion: @escaping (Result<Bool, Error>) -> Void) {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            do {
                try AudioSessionManager.shared.configureForRecordingAndSpeech()

                self.captureSession.beginConfiguration()

                if self.captureSession.canSetSessionPreset(.hd1920x1080) {
                    self.captureSession.sessionPreset = .hd1920x1080
                } else if self.captureSession.canSetSessionPreset(.hd1280x720) {
                    self.captureSession.sessionPreset = .hd1280x720
                } else {
                    self.captureSession.sessionPreset = .high
                }

                // Video is optional if user denied camera permission (plays on gradient fallback)
                var videoOk = false
                if AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                    do {
                        try self.addVideoInput(position: self.currentCameraPosition)
                        if self.captureSession.canAddOutput(self.videoOutput) {
                            self.videoOutput.alwaysDiscardsLateVideoFrames = true
                            self.videoOutput.videoSettings = [
                                kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)
                            ]
                            self.videoOutput.setSampleBufferDelegate(self, queue: self.videoOutputQueue)
                            self.captureSession.addOutput(self.videoOutput)
                            self.configureVideoConnection()
                            videoOk = true
                        }
                    } catch {
                        videoOk = false
                    }
                }
                self.isVideoAvailable = videoOk

                // Microphone is required for speech recognition
                try self.addAudioInput()
                if self.captureSession.canAddOutput(self.audioOutput) {
                    self.audioOutput.setSampleBufferDelegate(self, queue: self.audioOutputQueue)
                    self.captureSession.addOutput(self.audioOutput)
                } else {
                    throw CameraManagerError.cannotAddAudioOutput
                }

                self.captureSession.commitConfiguration()

                DispatchQueue.main.async {
                    if videoOk {
                        let preview = AVCaptureVideoPreviewLayer(session: self.captureSession)
                        preview.videoGravity = .resizeAspectFill
                        if preview.connection?.isVideoOrientationSupported == true {
                            preview.connection?.videoOrientation = .portrait
                        }
                        self.previewLayer = preview
                    } else {
                        self.previewLayer = nil
                    }
                    completion(.success(videoOk))
                }
            } catch {
                self.captureSession.commitConfiguration()
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }

    public func startSession() {
        sessionQueue.async { [weak self] in
            guard let self = self, !self.captureSession.isRunning else { return }
            self.captureSession.startRunning()
            self.isSessionRunning = self.captureSession.isRunning
        }
    }

    public func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            self.setTorchInternal(enabled: false)
            if self.captureSession.isRunning {
                self.captureSession.stopRunning()
            }
            self.isSessionRunning = false
        }
    }

    public func switchCamera() {
        sessionQueue.async { [weak self] in
            guard let self = self, self.isVideoAvailable else { return }
            self.setTorchInternal(enabled: false)
            self.captureSession.beginConfiguration()

            let newPosition: AVCaptureDevice.Position = (self.currentCameraPosition == .front) ? .back : .front
            if let currentInput = self.videoInput {
                self.captureSession.removeInput(currentInput)
            }

            do {
                try self.addVideoInput(position: newPosition)
                self.currentCameraPosition = newPosition
                self.configureVideoConnection()
            } catch {
                print("[CameraManager] Switch camera failed: \(error.localizedDescription)")
            }

            self.captureSession.commitConfiguration()
        }
    }

    public func setFlash(enabled: Bool) {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            self.isFlashOn = enabled && self.currentCameraPosition == .back
            self.setTorchInternal(enabled: self.isFlashOn)
        }
    }

    private func setTorchInternal(enabled: Bool) {
        guard let device = videoInput?.device, device.hasTorch, device.isTorchAvailable else { return }
        do {
            try device.lockForConfiguration()
            device.torchMode = enabled ? .on : .off
            device.unlockForConfiguration()
        } catch {
            print("[CameraManager] Torch configuration failed: \(error.localizedDescription)")
        }
    }

    private func configureVideoConnection() {
        if let connection = videoOutput.connection(with: .video) {
            if connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }
            if connection.isVideoMirroringSupported {
                connection.isVideoMirrored = (currentCameraPosition == .front)
            }
        }
    }

    private func addVideoInput(position: AVCaptureDevice.Position) throws {
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .builtInTrueDepthCamera],
            mediaType: .video,
            position: position
        )
        guard let device = discovery.devices.first else {
            throw CameraManagerError.cameraDeviceNotFound
        }
        let input = try AVCaptureDeviceInput(device: device)
        if captureSession.canAddInput(input) {
            captureSession.addInput(input)
            videoInput = input
        } else {
            throw CameraManagerError.cannotAddVideoInput
        }
    }

    private func addAudioInput() throws {
        guard let audioDevice = AVCaptureDevice.default(for: .audio) else {
            throw CameraManagerError.audioDeviceNotFound
        }
        let input = try AVCaptureDeviceInput(device: audioDevice)
        if captureSession.canAddInput(input) {
            captureSession.addInput(input)
            audioInput = input
        } else {
            throw CameraManagerError.cannotAddAudioInput
        }
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureAudioDataOutputSampleBufferDelegate {
    public func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        if output == videoOutput {
            videoRecorder?.appendVideoSampleBuffer(sampleBuffer)
        } else if output == audioOutput {
            videoRecorder?.appendAudioSampleBuffer(sampleBuffer)
            speechRecognizer?.appendAudioSampleBuffer(sampleBuffer)
        }
    }
}

public enum CameraManagerError: LocalizedError {
    case cameraDeviceNotFound
    case audioDeviceNotFound
    case cannotAddVideoInput
    case cannotAddAudioInput
    case cannotAddVideoOutput
    case cannotAddAudioOutput

    public var errorDescription: String? {
        switch self {
        case .cameraDeviceNotFound: return "Camera device not found."
        case .audioDeviceNotFound: return "Microphone device not found."
        case .cannotAddVideoInput: return "Cannot add camera video input."
        case .cannotAddAudioInput: return "Cannot add microphone audio input."
        case .cannotAddVideoOutput: return "Cannot configure video output."
        case .cannotAddAudioOutput: return "Cannot configure audio output."
        }
    }
}
