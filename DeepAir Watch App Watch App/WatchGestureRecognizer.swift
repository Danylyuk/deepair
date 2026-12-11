//
//  WatchGestureRecognizer.swift
//  DeepAir Watch App
//
//  Класифікує флік зап'ястком (§5A). On-device, шле тільки EVENT (напрямок).
//

import CoreMotion
import Foundation

final class WatchGestureRecognizer {

    /// Викликається при розпізнаному фліку (на черзі motion).
    var onGesture: ((GestureDirection) -> Void)?
    /// Жива магнітуда (g) для дебагу — викликається ~10 разів/сек.
    var onMagnitude: ((Double) -> Void)?

    private var isArmed = true
    private var lastGestureTime: TimeInterval = 0
    private var magnitudeTick = 0

    /// Один семпл userAcceleration (у g).
    func process(_ acceleration: CMAcceleration) {
        let x = acceleration.x
        let y = acceleration.y
        let z = acceleration.z
        let magnitude = (x * x + y * y + z * z).squareRoot()

        // Тротлимо вивід магнітуди до ~10Гц (кожен 5-й семпл при 50Гц).
        magnitudeTick += 1
        if magnitudeTick % 5 == 0 {
            onMagnitude?(magnitude)
        }

        let now = Date().timeIntervalSince1970
        let cooldownSec = WatchTuning.cooldownMs / 1000.0

        // Перезброєння: чекаємо, поки рука заспокоїться + мине cooldown (§5A п.7).
        if !isArmed {
            if magnitude < WatchTuning.rearmThreshold, now - lastGestureTime > cooldownSec {
                isArmed = true
            }
            return
        }

        // Старт жесту: пік magnitude вище порогу (§5A п.3).
        guard magnitude > WatchTuning.flickThreshold else { return }

        // Дебаунс по часу.
        guard now - lastGestureTime > cooldownSec else { return }

        // Домінантна вісь = вісь з максимальним |abs| (§5A п.4).
        let absX = abs(x), absY = abs(y), absZ = abs(z)
        let axis: WatchTuning.Axis
        let positive: Bool
        if absX >= absY && absX >= absZ {
            axis = .x; positive = x > 0
        } else if absY >= absX && absY >= absZ {
            axis = .y; positive = y > 0
        } else {
            axis = .z; positive = z > 0
        }

        guard let gesture = WatchTuning.direction(forAxis: axis, positive: positive) else {
            // Z-вісь ігноруємо — не зброюємо/не дебаунсимо.
            return
        }

        lastGestureTime = now
        isArmed = false
        onGesture?(gesture)
    }

    func reset() {
        isArmed = true
        lastGestureTime = 0
    }
}
