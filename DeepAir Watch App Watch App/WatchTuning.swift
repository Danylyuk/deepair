//
//  WatchTuning.swift
//  DeepAir Watch App
//
//  Константи Watch-пайплайну (§7A) + маппінг осей (§5A крок 5).
//  ⚠️ Маппінг осей — ПЕРША річ, яку треба відкалібрувати на живому девайсі.
//

import Foundation

/// Напрямок жесту. rawValue має збігатися з iPhone-стороною — це рядок,
/// який летить через WCSession ("down"/"up"/"left"/"right").
enum GestureDirection: String, CaseIterable {
    case up
    case down
    case left
    case right

    var label: String {
        switch self {
        case .up:    return "⬆︎ UP"
        case .down:  return "⬇︎ DOWN"
        case .left:  return "⬅︎ LEFT"
        case .right: return "➡︎ RIGHT"
        }
    }
}

enum WatchTuning {

    /// Поріг magnitude (g) для детекції фліка.
    /// Стартово 1.4 (легше ловиться на калібровці; потім піднімемо, щоб
    /// прибрати випадкові спрацювання).
    static let flickThreshold: Double = 1.4
    /// Пауза між жестами (мс).
    static let cooldownMs: Double = 500
    /// Magnitude, нижче якого вважаємо «рука заспокоїлась».
    static let rearmThreshold: Double = 0.3
    /// Частота зчитування IMU (Гц).
    static let motionHz: Double = 50

    enum Axis { case x, y, z }

    /// Маппінг домінантної осі + знаку → ФІЗИЧНИЙ напрямок руху (§5A крок 5).
    /// Детекція має казати ПРАВДУ про рух; «натуральність» (рух вгору→сторінка вниз)
    /// живе у ActionDispatcher на iPhone — не тут.
    ///   +Y → UP,    -Y → DOWN
    ///   +X → RIGHT, -X → LEFT
    ///   Z (від/до екрана) — ігноруємо.
    /// ⚠️ Калібрувати тут під реальну руку: якщо флік вгору детектиться як DOWN —
    /// поміняй знак ТІЛЬКИ для цієї осі.
    static func direction(forAxis axis: Axis, positive: Bool) -> GestureDirection? {
        switch axis {
        case .y: return positive ? .up : .down
        case .x: return positive ? .right : .left
        case .z: return nil
        }
    }
}
