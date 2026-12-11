//
//  CameraManager.swift
//  DeepAir
//
//  AVCaptureSession, фронтальна камера, 640×480, кадри на фонову чергу (§3A.4).
//  Активний ТІЛЬКИ в Camera Mode — стартує/стопиться явно.
//

import AVFoundation
import Combine

final class CameraManager: NSObject, ObservableObject {

    let session = AVCaptureSession()

    /// Прев'ю-шар для мініпрев'ю в оверлеї.
    let previewLayer: AVCaptureVideoPreviewLayer

    /// Кадри віддаються сюди на фоновій черзі.
    var sampleBufferHandler: ((CMSampleBuffer) -> Void)?

    private let videoQueue = DispatchQueue(label: "space.deepair.camera.video")
    private let videoOutput = AVCaptureVideoDataOutput()
    private var isConfigured = false

    @Published private(set) var isRunning = false
    @Published private(set) var authorizationDenied = false

    override init() {
        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        super.init()
    }

    // MARK: - Життєвий цикл

    /// Запитує доступ і стартує сесію. Викликати при вході у Camera Mode.
    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndRun()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard let self else { return }
                if granted {
                    self.configureAndRun()
                } else {
                    DispatchQueue.main.async { self.authorizationDenied = true }
                }
            }
        default:
            DispatchQueue.main.async { self.authorizationDenied = true }
        }
    }

    func stop() {
        videoQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
            DispatchQueue.main.async { self.isRunning = false }
        }
    }

    // MARK: - Конфігурація

    private func configureAndRun() {
        videoQueue.async { [weak self] in
            guard let self else { return }
            if !self.isConfigured {
                self.configureSession()
            }
            guard self.isConfigured, !self.session.isRunning else { return }
            self.session.startRunning()
            DispatchQueue.main.async { self.isRunning = true }
        }
    }

    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .vga640x480 // 640×480 (§3A.4)

        guard let device = AVCaptureDevice.default(
            .builtInWideAngleCamera, for: .video, position: .front
        ), let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }
        session.addInput(input)

        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        videoOutput.setSampleBufferDelegate(self, queue: videoQueue)

        guard session.canAddOutput(videoOutput) else {
            session.commitConfiguration()
            return
        }
        session.addOutput(videoOutput)

        if let connection = videoOutput.connection(with: .video) {
            if connection.isVideoMirroringSupported {
                connection.isVideoMirrored = false // дзеркалимо самі у детекторі (§5B)
            }
            if #available(iOS 17.0, *) {
                connection.videoRotationAngle = 90
            } else if connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }
        }

        session.commitConfiguration()
        isConfigured = true
    }
}

// MARK: - Кадри з камери (фонова черга)
extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        sampleBufferHandler?(sampleBuffer)
    }
}
