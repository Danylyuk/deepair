//
//  InputModeManager.swift
//  DeepAir
//
//  Перемикач режимів вводу (§3A.1, §5, §10). Watch-First: якщо Watch
//  доступний — Watch Mode; інакше — Camera Mode.
//

import Foundation
import Combine

enum InputMode: String {
    case watch
    case camera

    var badgeText: String {
        switch self {
        case .watch:  return "⌚ Watch"
        case .camera: return "📷 Camera"
        }
    }
}

@MainActor
final class InputModeManager: ObservableObject {

    /// Поточний режим. Похідний від доступності Watch.
    @Published private(set) var mode: InputMode = .camera

    /// Чи досяжний Watch (isReachable + апка активна на Watch).
    @Published private(set) var watchReachable = false

    /// Чи активована WCSession і Watch у принципі спарений.
    @Published private(set) var watchPaired = false

    /// Оновлюється мостом при зміні isReachable.
    func updateWatchReachability(_ reachable: Bool) {
        watchReachable = reachable
        recomputeMode()
    }

    func updateWatchPaired(_ paired: Bool) {
        watchPaired = paired
        recomputeMode()
    }

    private func recomputeMode() {
        // Watch-First: щойно Watch досяжний — переходимо у Watch Mode,
        // інакше падаємо на Camera Mode (§5B, §12 «обробляти gracefully»).
        mode = watchReachable ? .watch : .camera
    }
}
