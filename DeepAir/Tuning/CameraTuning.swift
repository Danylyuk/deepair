//
//  CameraTuning.swift
//  DeepAir
//
//  Усі константи Camera-пайплайну (§7B). Тюнінг через код, як у ТЗ.
//

import CoreGraphics

enum CameraTuning {
    /// Мін. зсув руки по домінантній осі (частка кадру 0…1).
    static let swipeDistance: CGFloat = 0.22
    /// Мін. швидкість руху (одиниць кадру за секунду).
    static let minVelocity: CGFloat = 0.8
    /// Вікно аналізу руху (мс).
    static let gestureWindowMs: Double = 500
    /// Пауза після зареєстрованого жесту (мс).
    static let cooldownMs: Double = 700
    /// Поріг швидкості, нижче якого вважаємо «рука заспокоїлась».
    static let rearmVelocity: CGFloat = 0.3
    /// Кадрів для ковзного середнього (згладжування).
    static let smoothingFrames: Int = 3
    /// Кадрів/сек, що проганяємо через Vision.
    static let visionFPS: Int = 20
    /// Поріг впевненості Vision для точки руки.
    static let minConfidence: Float = 0.5
}
