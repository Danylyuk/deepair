//
//  WatchBridge.swift
//  DeepAir
//
//  WCSession-делегат на iPhone (§3A.7, §3C). Отримує ["gesture": "..."]
//  від Watch → віддає у ActionDispatcher. Стежить за isReachable → оновлює
//  InputModeManager.
//

import Foundation
import Combine
import WatchConnectivity

@MainActor
final class WatchBridge: NSObject, ObservableObject {

    private let modeManager: InputModeManager
    private let confirmer: GestureConfirmer

    /// Останній жест, отриманий від Watch (для дебагу/оверлею).
    @Published var lastWatchGesture: GestureDirection?

    init(modeManager: InputModeManager, confirmer: GestureConfirmer) {
        self.modeManager = modeManager
        self.confirmer = confirmer
        super.init()
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    /// Обробка повідомлення від Watch. Викликається на MainActor.
    private func handleMessage(_ message: [String: Any]) {
        // Будь-яке повідомлення = годинник точно досяжний ПРЯМО ЗАРАЗ.
        // Робимо перемикання в Watch Mode надійним навіть якщо
        // sessionReachabilityDidChange не спрацював (асиметрія isReachable).
        modeManager.updateWatchReachability(true)

        guard let raw = message["gesture"] as? String else { return }

        // Тестове повідомлення з кроку 2 (§13) — лише логуємо.
        if raw == "test" {
            print("[WatchBridge] received test ping from Watch")
            return
        }

        guard let gesture = GestureDirection(rawValue: raw) else {
            print("[WatchBridge] unknown gesture: \(raw)")
            return
        }

        print("[WatchBridge] received: \(gesture.rawValue)")
        lastWatchGesture = gesture
        // Варіант Б: не діємо одразу — віддаємо в Confirmer на підтвердження камерою.
        confirmer.report(.watch, gesture)
    }

    private func refreshReachability(_ session: WCSession) {
        modeManager.updateWatchReachability(session.isReachable)
        #if os(iOS)
        modeManager.updateWatchPaired(session.isPaired)
        #endif
    }
}

// MARK: - WCSessionDelegate
// Методи делегата викликаються НЕ на MainActor — хопаємо в main.
extension WatchBridge: WCSessionDelegate {

    nonisolated func session(_ session: WCSession,
                             activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        Task { @MainActor in
            self.refreshReachability(session)
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.refreshReachability(session)
        }
    }

    nonisolated func session(_ session: WCSession,
                             didReceiveMessage message: [String: Any]) {
        Task { @MainActor in
            self.handleMessage(message)
        }
    }

    nonisolated func session(_ session: WCSession,
                             didReceiveMessage message: [String: Any],
                             replyHandler: @escaping ([String: Any]) -> Void) {
        replyHandler(["ack": true])
        Task { @MainActor in
            self.handleMessage(message)
        }
    }

    // Обов'язкові на iOS для повторної активації при зміні Watch.
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // Реактивуємо, щоб підхопити можливу зміну спареного Watch.
        WCSession.default.activate()
    }
}
