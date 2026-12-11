//
//  CameraController.swift
//  DeepAir
//
//  Координатор Camera-пайплайну: зв'язує CameraManager → HandPoseDetector →
//  CameraGestureRecognizer → ActionDispatcher. Стартує лише в Camera Mode.
//  (Допоміжний клас понад §11 — тримає ContentView чистим.)
//

import SwiftUI
import AVFoundation
import Combine

@MainActor
final class CameraController: ObservableObject {

    @Published private(set) var handDetected = false
    @Published private(set) var isActive = false
    @Published private(set) var authorizationDenied = false

    let manager = CameraManager()
    private let detector = HandPoseDetector()
    private let recognizer = CameraGestureRecognizer()
    private let confirmer: GestureConfirmer

    init(confirmer: GestureConfirmer) {
        self.confirmer = confirmer

        // Дзеркалимо стан відмови в доступі з менеджера.
        manager.$authorizationDenied
            .receive(on: DispatchQueue.main)
            .assign(to: &$authorizationDenied)

        // Кадри камери (фон) → Vision → розпізнавач свайпів.
        manager.sampleBufferHandler = { [weak self] sampleBuffer in
            guard let self else { return }
            let observation = self.detector.detect(in: sampleBuffer)
            self.recognizer.process(observation)
        }

        // Жест (фон) → Confirmer (main). Варіант Б: підтверджує жест годинника.
        recognizer.onGesture = { [weak self] gesture in
            Task { @MainActor in
                self?.confirmer.report(.camera, gesture)
            }
        }

        recognizer.onHandPresenceChange = { [weak self] present in
            Task { @MainActor in
                self?.handDetected = present
            }
        }
    }

    var previewLayer: AVCaptureVideoPreviewLayer { manager.previewLayer }

    func start() {
        guard !isActive else { return }
        isActive = true
        recognizer.reset()
        manager.start()
    }

    func stop() {
        guard isActive else { return }
        isActive = false
        handDetected = false
        manager.stop()
        recognizer.reset()
    }
}
