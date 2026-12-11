//
//  ActionDispatcher.swift
//  DeepAir
//
//  Єдина точка: жест (з будь-якого джерела) → дія над WebViewModel (§6, §14).
//  Не знає, звідки прийшов жест — просто виконує дію.
//

import SwiftUI
import Combine
import UIKit

enum GestureSource {
    case watch
    case camera
}

@MainActor
final class ActionDispatcher: ObservableObject {

    private let web: WebViewModel

    /// Останній виконаний жест + джерело (для StatusOverlay / дебагу).
    @Published var lastGesture: GestureDirection?
    @Published var lastSource: GestureSource?

    private let haptics = UIImpactFeedbackGenerator(style: .light)

    init(web: WebViewModel) {
        self.web = web
        haptics.prepare()
    }

    /// Мапінг жест → дія. НАТУРАЛЬНА логіка (як свайп пальцем по екрану):
    /// gesture = напрямок ФІЗИЧНОГО руху руки/пальця.
    ///   рух ВГОРУ   → сторінка йде вниз (свайп пальцем вгору = контент вниз)
    ///   рух ВНИЗ    → сторінка йде вгору
    ///   рух ВПРАВО  → назад (як iOS-свайп від лівого краю)
    ///   рух ВЛІВО   → вперед
    func handle(_ gesture: GestureDirection, source: GestureSource) {
        switch gesture {
        case .up:
            web.scrollByViewport(0.7)   // сторінка вниз
        case .down:
            web.scrollByViewport(-0.7)  // сторінка вгору
        case .right:
            web.goBack()
        case .left:
            web.goForward()
        }

        lastGesture = gesture
        lastSource = source
        haptics.impactOccurred()
        haptics.prepare()
    }

    /// Double Tap (Watch-бонус, §6) → reload.
    func handleReload() {
        web.reload()
        haptics.impactOccurred()
        haptics.prepare()
    }
}
