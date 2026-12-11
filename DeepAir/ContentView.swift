//
//  ContentView.swift
//  DeepAir
//
//  Головний екран. Варіант Б: годинник І камера працюють ОДНОЧАСНО, обидва
//  шлють детекції в GestureConfirmer, який виконує дію лише при збігу (AND).
//

import SwiftUI

struct ContentView: View {

    @StateObject private var web: WebViewModel
    @StateObject private var dispatcher: ActionDispatcher
    @StateObject private var confirmer: GestureConfirmer
    @StateObject private var modeManager: InputModeManager
    @StateObject private var watchBridge: WatchBridge
    @StateObject private var camera: CameraController

    @AppStorage("didOnboard") private var didOnboard = false
    @State private var addressText = ""

    private static let homeURL = URL(string: "https://www.google.com")!

    @MainActor
    init() {
        let web = WebViewModel()
        let dispatcher = ActionDispatcher(web: web)
        let confirmer = GestureConfirmer(dispatcher: dispatcher)
        let modeManager = InputModeManager()
        _web = StateObject(wrappedValue: web)
        _dispatcher = StateObject(wrappedValue: dispatcher)
        _confirmer = StateObject(wrappedValue: confirmer)
        _modeManager = StateObject(wrappedValue: modeManager)
        _watchBridge = StateObject(wrappedValue: WatchBridge(modeManager: modeManager, confirmer: confirmer))
        _camera = StateObject(wrappedValue: CameraController(confirmer: confirmer))
    }

    var body: some View {
        ZStack {
            browser

            if !didOnboard {
                OnboardingView {
                    didOnboard = true
                    startInputs()
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            watchBridge.activate()
            web.load(Self.homeURL)
            if didOnboard { startInputs() }
        }
    }

    private var browser: some View {
        VStack(spacing: 0) {
            AddressBar(web: web, text: $addressText) { url in
                web.load(url)
            }

            ZStack(alignment: .topTrailing) {
                WebViewContainer(model: web)
                    .ignoresSafeArea(edges: .bottom)

                // Єдине плаваюче вікно: камера + статус обох сенсорів + остання дія.
                FloatingCameraView(
                    previewLayer: camera.previewLayer,
                    fingerDetected: camera.handDetected,
                    watchReachable: modeManager.watchReachable,
                    pendingWatch: confirmer.pendingWatch,
                    pendingCamera: confirmer.pendingCamera,
                    lastActionLabel: dispatcher.lastGesture?.label
                )
            }
        }
    }

    /// Варіант Б вимагає, щоб ОБИДВА сенсори працювали одночасно.
    private func startInputs() {
        camera.start()
    }
}

#Preview {
    ContentView()
}
