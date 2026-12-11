//
//  GestureAction.swift
//  DeepAir
//
//  Спільний словник жестів. Обидва пайплайни (Watch §5A і Camera §5B)
//  конвертують свій сирий сигнал у GestureDirection, а ActionDispatcher (§6)
//  виконує дію — не знаючи, звідки прийшов жест.
//

import Foundation

/// Напрямок жесту. rawValue — це рядок, який Watch шле через WCSession
/// ("down"/"up"/"left"/"right"). Camera-пайплайн створює ті самі значення локально.
enum GestureDirection: String, CaseIterable, Sendable {
    case up
    case down
    case left
    case right

    /// Людиночитабельний підпис для StatusOverlay / дебагу.
    var label: String {
        switch self {
        case .up:    return "⬆︎ UP"
        case .down:  return "⬇︎ DOWN"
        case .left:  return "⬅︎ LEFT"
        case .right: return "➡︎ RIGHT"
        }
    }
}
