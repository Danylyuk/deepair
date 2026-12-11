//
//  GestureConfirmer.swift
//  DeepAir
//
//  Варіант Б — строге підтвердження (AND). Дія виконується ТІЛЬКИ якщо
//  обидва сенсори (годинник І камера) розпізнали ОДНАКОВИЙ напрямок у межах
//  вікна підтвердження. Менше випадкових спрацювань ціною швидкості.
//
//  Обидва пайплайни шлють свої детекції сюди; Confirmer вирішує КОЛИ діяти,
//  ActionDispatcher — ЩО робити.
//

import Foundation
import Combine

@MainActor
final class GestureConfirmer: ObservableObject {

    private let dispatcher: ActionDispatcher

    /// Вікно, у яке другий сенсор має підтвердити той самий жест (сек).
    /// Камера повільніша за годинник — даємо запас.
    var window: TimeInterval = 1.0
    /// Пауза після підтвердженої дії, щоб не задвоїти (сек).
    var cooldown: TimeInterval = 0.7

    /// Що зараз «висить» від кожного сенсора (для індикації очікування в UI).
    @Published private(set) var pendingWatch: GestureDirection?
    @Published private(set) var pendingCamera: GestureDirection?

    private struct Pending {
        let direction: GestureDirection
        let time: TimeInterval
    }

    private var slots: [GestureSource: Pending] = [:]
    private var lastFired: TimeInterval = 0
    private var expiryTask: Task<Void, Never>?

    init(dispatcher: ActionDispatcher) {
        self.dispatcher = dispatcher
    }

    /// Сенсор повідомляє розпізнаний напрямок. Якщо інший сенсор уже має
    /// той самий напрямок у вікні — виконуємо дію.
    func report(_ source: GestureSource, _ direction: GestureDirection) {
        let now = ProcessInfo.processInfo.systemUptime

        // Кулдаун після щойно виконаної дії.
        guard now - lastFired >= cooldown else { return }

        pruneExpired(at: now)

        let other: GestureSource = (source == .watch) ? .camera : .watch
        if let match = slots[other], match.direction == direction,
           now - match.time <= window {
            // ОБИДВА згодні → виконуємо (AND).
            slots.removeAll()
            lastFired = now
            syncPublished()
            dispatcher.handle(direction, source: source)
        } else {
            // Чекаємо на підтвердження від іншого сенсора.
            slots[source] = Pending(direction: direction, time: now)
            syncPublished()
            scheduleExpiry()
        }
    }

    private func pruneExpired(at now: TimeInterval) {
        slots = slots.filter { now - $0.value.time <= window }
    }

    private func syncPublished() {
        pendingWatch = slots[.watch]?.direction
        pendingCamera = slots[.camera]?.direction
    }

    /// Прибрати застарілі «висячі» детекції після вікна (щоб індикатор згас).
    private func scheduleExpiry() {
        expiryTask?.cancel()
        let windowNs = UInt64(window * 1_000_000_000)
        expiryTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: windowNs)
            guard let self else { return }
            self.pruneExpired(at: ProcessInfo.processInfo.systemUptime)
            self.syncPublished()
        }
    }
}
