//
//  WatchRuntimeSession.swift
//  DeepAir Watch App
//
//  WKExtendedRuntimeSession — тримає апку живою (і CMMotion, і WCSession),
//  коли користувач опускає руку / екран гасне. Без цього годинник засинає
//  після кількох помахів і перестає бачити жести (§12 «фонова робота Watch»).
//
//  Потребує WKBackgroundModes у Info.plist (виставлено через build settings).
//

import Foundation
import WatchKit

final class WatchRuntimeSession: NSObject, WKExtendedRuntimeSessionDelegate {

    private var session: WKExtendedRuntimeSession?

    /// Чи активна сесія (для дебагу/UI).
    var isActive: Bool { session?.state == .running }

    /// Колбек зміни стану (для індикації в UI).
    var onStateChange: ((String) -> Void)?

    func start() {
        guard session == nil || session?.state == .invalid else { return }
        let newSession = WKExtendedRuntimeSession()
        newSession.delegate = self
        newSession.start()
        session = newSession
    }

    func stop() {
        session?.invalidate()
        session = nil
        onStateChange?("stopped")
    }

    // MARK: - WKExtendedRuntimeSessionDelegate

    func extendedRuntimeSessionDidStart(_ extendedRuntimeSession: WKExtendedRuntimeSession) {
        print("[Runtime] session started")
        onStateChange?("running")
    }

    func extendedRuntimeSessionWillExpire(_ extendedRuntimeSession: WKExtendedRuntimeSession) {
        print("[Runtime] session will expire — restarting")
        onStateChange?("expiring")
        // Спроба перезапуститись, щоб тримати сесію довше за стандартний ліміт.
        session = nil
        start()
    }

    func extendedRuntimeSession(_ extendedRuntimeSession: WKExtendedRuntimeSession,
                                didInvalidateWith reason: WKExtendedRuntimeSessionInvalidationReason,
                                error: Error?) {
        print("[Runtime] invalidated: reason=\(reason.rawValue) error=\(error?.localizedDescription ?? "none")")
        onStateChange?("invalid(\(reason.rawValue))")
        session = nil
    }
}
