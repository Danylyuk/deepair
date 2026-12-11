//
//  CameraGestureRecognizer.swift
//  DeepAir
//
//  З потоку опорних точок руки визначає свайп (§5B). Працює на фоновій черзі;
//  результат віддає через onGesture.
//

import Foundation
import CoreGraphics

final class CameraGestureRecognizer {

    /// Викликається при розпізнаному жесті (на фоновій черзі камери).
    var onGesture: ((GestureDirection) -> Void)?
    /// Викликається при зміні присутності руки в кадрі.
    var onHandPresenceChange: ((Bool) -> Void)?

    private struct Sample {
        let point: CGPoint      // вже дзеркалена по X
        let time: TimeInterval
    }

    private var buffer: [Sample] = []
    private var smoothingWindow: [CGPoint] = []
    private var lastGestureTime: TimeInterval = 0
    private var isArmed = true
    private var handPresent = false

    /// Прогнати одну детекцію. nil → руки в кадрі немає.
    func process(_ observation: HandObservation?) {
        guard let observation else {
            if handPresent {
                handPresent = false
                onHandPresenceChange?(false)
            }
            buffer.removeAll()
            smoothingWindow.removeAll()
            return
        }

        if !handPresent {
            handPresent = true
            onHandPresenceChange?(true)
        }

        // Дзеркало фронтальної камери — інвертуємо X (§5B).
        let mirrored = CGPoint(x: 1.0 - observation.point.x, y: observation.point.y)

        // Згладжування: ковзне середнє по останніх кадрах.
        smoothingWindow.append(mirrored)
        if smoothingWindow.count > CameraTuning.smoothingFrames {
            smoothingWindow.removeFirst()
        }
        let smoothed = averagePoint(smoothingWindow)

        // Буфер позицій за вікно аналізу.
        let now = observation.timestamp
        buffer.append(Sample(point: smoothed, time: now))
        let windowSec = CameraTuning.gestureWindowMs / 1000.0
        buffer.removeAll { now - $0.time > windowSec }

        evaluate(now: now)
    }

    private func evaluate(now: TimeInterval) {
        let cooldownSec = CameraTuning.cooldownMs / 1000.0

        guard let first = buffer.first, let last = buffer.last, buffer.count >= 2 else { return }

        let dt = last.time - first.time
        guard dt > 0 else { return }

        let dx = last.point.x - first.point.x
        let dy = last.point.y - first.point.y

        let absX = abs(dx)
        let absY = abs(dy)
        let dominant = max(absX, absY)
        let velocity = dominant / CGFloat(dt)

        // Перезброєння: чекаємо, поки рух не заспокоїться (§5B п.7).
        if !isArmed {
            if velocity < CameraTuning.rearmVelocity, now - lastGestureTime > cooldownSec {
                isArmed = true
            }
            return
        }

        // Дебаунс по часу.
        guard now - lastGestureTime > cooldownSec else { return }

        // Пороги по дистанції та швидкості.
        guard dominant > CameraTuning.swipeDistance,
              velocity > CameraTuning.minVelocity else { return }

        let gesture: GestureDirection
        if absX > absY {
            gesture = dx > 0 ? .right : .left
        } else {
            // Vision: y росте вгору. dy>0 → рука вгору → UP.
            gesture = dy > 0 ? .up : .down
        }

        lastGestureTime = now
        isArmed = false
        buffer.removeAll()
        onGesture?(gesture)
    }

    private func averagePoint(_ points: [CGPoint]) -> CGPoint {
        guard !points.isEmpty else { return .zero }
        let sum = points.reduce(CGPoint.zero) { CGPoint(x: $0.x + $1.x, y: $0.y + $1.y) }
        return CGPoint(x: sum.x / CGFloat(points.count), y: sum.y / CGFloat(points.count))
    }

    func reset() {
        buffer.removeAll()
        smoothingWindow.removeAll()
        isArmed = true
        handPresent = false
    }
}
