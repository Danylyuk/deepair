//
//  WatchPhoneBridge.swift
//  DeepAir Watch App
//
//  WCSession-делегат на Watch (§3B.4, §3C). Шле результат класифікації жесту
//  на iPhone. Передаємо тільки EVENT ("down"/"up"/...), не сирий IMU.
//

import Foundation
import Combine
import WatchConnectivity
import WatchKit

@MainActor
final class WatchPhoneBridge: NSObject, ObservableObject {

    @Published private(set) var isReachable = false
    @Published private(set) var activated = false
    @Published var lastSent: GestureDirection?

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    /// Відправити жест на iPhone. Працює тільки якщо isReachable.
    func send(_ gesture: GestureDirection) {
        let session = WCSession.default
        guard session.isReachable else { return }

        session.sendMessage(["gesture": gesture.rawValue], replyHandler: nil) { error in
            print("[WatchPhoneBridge] send error: \(error.localizedDescription)")
        }
        lastSent = gesture
        // Тактильний клік при відправці (§6).
        WKInterfaceDevice.current().play(.click)
    }

    /// Тестове повідомлення для кроку 2 (§13).
    func sendTest() {
        let session = WCSession.default
        guard session.isReachable else { return }
        session.sendMessage(["gesture": "test"], replyHandler: nil, errorHandler: nil)
    }

    private func refresh(_ session: WCSession) {
        isReachable = session.isReachable
        activated = session.activationState == .activated
    }
}

// MARK: - WCSessionDelegate (викликається НЕ на MainActor → хопаємо в main)
extension WatchPhoneBridge: WCSessionDelegate {

    nonisolated func session(_ session: WCSession,
                             activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        Task { @MainActor in self.refresh(session) }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in self.refresh(session) }
    }
}
