//
//  WatchMotionManager.swift
//  DeepAir Watch App
//
//  CMMotionManager на 50Hz (§3B.2). Дає userAcceleration (прискорення без
//  гравітації). Активний поки Watch-апка у foreground.
//

import CoreMotion
import Foundation

final class WatchMotionManager {

    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()

    /// Викликається на кожен семпл motion (НЕ на main).
    var onSample: ((CMAcceleration) -> Void)?

    init() {
        queue.maxConcurrentOperationCount = 1
        queue.qualityOfService = .userInteractive
    }

    var isAvailable: Bool {
        motionManager.isDeviceMotionAvailable
    }

    func start() {
        guard motionManager.isDeviceMotionAvailable else { return }
        guard !motionManager.isDeviceMotionActive else { return }

        // ВАЖЛИВО: deviceMotion дає userAcceleration з прибраною гравітацією
        // (НЕ startAccelerometerUpdates — там є гравітація). §12.
        motionManager.deviceMotionUpdateInterval = 1.0 / WatchTuning.motionHz
        motionManager.startDeviceMotionUpdates(to: queue) { [weak self] motion, _ in
            guard let self, let motion else { return }
            self.onSample?(motion.userAcceleration)
        }
    }

    func stop() {
        guard motionManager.isDeviceMotionActive else { return }
        motionManager.stopDeviceMotionUpdates()
    }
}
