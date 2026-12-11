//
//  WebViewContainer.swift
//  DeepAir
//
//  UIViewRepresentable над WKWebView + модель, що володіє самим webView
//  і дає методи навігації / скролу (§3A.3, §12).
//

import SwiftUI
import Combine
import WebKit

/// Володіє WKWebView і публікує стан навігації для UI.
/// Усі дії над web — на головному потоці.
@MainActor
final class WebViewModel: NSObject, ObservableObject {

    let webView: WKWebView

    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    @Published var pageTitle = ""

    private var observations: [NSKeyValueObservation] = []

    override init() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        self.webView = WKWebView(frame: .zero, configuration: config)
        super.init()

        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.keyboardDismissMode = .onDrag

        // Слідкуємо за станом навігації через KVO. Замикання KVO викликаються
        // не на MainActor — тому хопаємо в main перед оновленням @Published.
        observations.append(webView.observe(\.canGoBack, options: [.initial, .new]) { [weak self] wv, _ in
            let value = wv.canGoBack
            Task { @MainActor in self?.canGoBack = value }
        })
        observations.append(webView.observe(\.canGoForward, options: [.initial, .new]) { [weak self] wv, _ in
            let value = wv.canGoForward
            Task { @MainActor in self?.canGoForward = value }
        })
        observations.append(webView.observe(\.isLoading, options: [.initial, .new]) { [weak self] wv, _ in
            let value = wv.isLoading
            Task { @MainActor in self?.isLoading = value }
        })
        observations.append(webView.observe(\.title, options: [.new]) { [weak self] wv, _ in
            let value = wv.title ?? ""
            Task { @MainActor in self?.pageTitle = value }
        })
    }

    // MARK: - Навігація

    func load(_ url: URL) {
        webView.load(URLRequest(url: url))
    }

    func goBack() {
        if webView.canGoBack { webView.goBack() }
    }

    func goForward() {
        if webView.canGoForward { webView.goForward() }
    }

    func reload() {
        webView.reload()
    }

    // MARK: - Скрол (§12)

    /// Гортає на частину висоти viewport. Додатнє значення `fraction` гортає
    /// сторінку ВНИЗ (показує контент нижче), від'ємне — ВГОРУ.
    /// Пріоритет — нативний UIScrollView (плавно, без JS-лагу).
    func scrollByViewport(_ fraction: CGFloat) {
        let scrollView = webView.scrollView
        let viewportHeight = scrollView.frame.height
        let delta = viewportHeight * fraction

        let maxOffsetY = max(0, scrollView.contentSize.height - viewportHeight)
        let targetY = min(max(0, scrollView.contentOffset.y + delta), maxOffsetY)

        let newOffset = CGPoint(x: scrollView.contentOffset.x, y: targetY)
        scrollView.setContentOffset(newOffset, animated: true)
    }
}

/// Тонка обгортка SwiftUI над WKWebView, яким володіє модель.
struct WebViewContainer: UIViewRepresentable {
    let model: WebViewModel

    func makeUIView(context: Context) -> WKWebView {
        model.webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // Стан рендериться самим WKWebView; оновлювати тут нічого не треба.
    }
}
