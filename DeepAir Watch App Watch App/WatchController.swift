//
//  WatchController.swift
//  DeepAir Watch App
//
//  Оркестратор Watch-пайплайну: WatchMotionManager → WatchGestureRecognizer →
//  WatchPhoneBridge, + WKExtendedRuntimeSession щоб не засинати під час помахів.
//

import Foundation
import Combine

@MainActor
final class WatchController: ObservableObject {

    @Published private(set) var isRunning = false

    /// Що годинник РОЗПІЗНАВ останнім (навіть якщо на iPhone не дійшло).
    @Published private(set) var lastDetected: GestureDirection?
    @Published private(set) var detectedCount = 0
    /// Жива магнітуда прискорення (g) — доказ, що сенсор реально працює.
    @Published private(set) var liveMagnitude: Double = 0
    /// Лічильник сирих семплів IMU (росте ~10/сек якщо акселерометр цокає).
    @Published private(set) var sampleTicks = 0
    /// Стан extended runtime session (дебаг).
    @Published private(set) var runtimeState = "—"

    let bridge = WatchPhoneBridge()
    private let motion = WatchMotionManager()
    private let recognizer = WatchGestureRecognizer()
    private let runtime = WatchRuntimeSession()

    init() {
        recognizer.onGesture = { [weak self] gesture in
            Task { @MainActor in
                guard let self else { return }
                self.lastDetected = gesture
                self.detectedCount += 1
                self.bridge.send(gesture)
            }
        }
        recognizer.onMagnitude = { [weak self] mag in
            Task { @MainActor in
                self?.liveMagnitude = mag
                self?.sampleTicks += 1
            }
        }
        runtime.onStateChange = { [weak self] state in
            Task { @MainActor in self?.runtimeState = state }
        }
        bridge.activate()
    }

    var motionAvailable: Bool { motion.isAvailable }

    /// Старт сенсингу. Викликається автоматично при відкритті апки (onAppear)
    /// і кнопкою «Старт». Runtime session тримає все живим при опущеній руці.
    func start() {
        guard !isRunning else { return }
        recognizer.reset()
        detectedCount = 0
        lastDetected = nil
        sampleTicks = 0

        runtime.start() // тримати апку активною навіть коли екран гасне

        motion.onSample = { [weak self] acceleration in
            self?.recognizer.process(acceleration)
        }
        motion.start()
        isRunning = true
        bridge.sendTest() // hello-пінг → iPhone бачить годинник одразу
    }

    func stop() {
        guard isRunning else { return }
        motion.stop()
        motion.onSample = nil
        runtime.stop()
        liveMagnitude = 0
        isRunning = false
    }

    func sendTestPing() {
        bridge.sendTest()
    }
}
