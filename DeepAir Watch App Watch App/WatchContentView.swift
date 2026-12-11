//
//  WatchContentView.swift
//  DeepAir Watch App
//
//  Watch-UI (§4B): статус, Старт/Стоп, Тест, жива магнітуда + лічильник
//  детекції (дебаг). Сенсинг стартує автоматично при відкритті.
//

import SwiftUI

struct WatchContentView: View {
    @StateObject private var controller = WatchController()

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                // Статус з'єднання з iPhone.
                HStack(spacing: 4) {
                    Circle()
                        .fill(controller.bridge.isReachable ? Color.green : Color.secondary)
                        .frame(width: 8, height: 8)
                    Text(controller.bridge.isReachable ? "iPhone ●" : "iPhone ○")
                        .font(.caption2)
                }

                // Жива магнітуда — головний доказ, що акселерометр працює.
                // Ворушиш рукою → число стрибає. Стоїть на 0 → сенсор не йде.
                VStack(spacing: 0) {
                    Text(String(format: "%.2f g", controller.liveMagnitude))
                        .font(.system(size: 22, weight: .bold).monospacedDigit())
                        .foregroundStyle(controller.liveMagnitude > 1.4 ? .green : .primary)
                    Text("рух")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }

                // Старт / Стоп (НЕ блокується).
                Button {
                    controller.isRunning ? controller.stop() : controller.start()
                } label: {
                    Text(controller.isRunning ? "Стоп" : "Старт")
                        .frame(maxWidth: .infinity)
                }
                .tint(controller.isRunning ? .red : .green)

                Button {
                    controller.sendTestPing()
                } label: {
                    Text("Тест зв'язку")
                        .font(.caption)
                        .frame(maxWidth: .infinity)
                }
                .tint(.blue)

                Divider()

                // Дебаг детекції + сенсора.
                VStack(spacing: 2) {
                    Text("motion: \(controller.motionAvailable ? "yes" : "NO")  семпли: \(controller.sampleTicks)")
                        .font(.system(size: 9).monospaced())
                        .foregroundStyle(controller.sampleTicks > 0 ? .green : .red)
                    Text("Детектовано: \(controller.detectedCount)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(controller.lastDetected?.label ?? "—")
                        .font(.caption.monospaced().bold())
                    Text("session: \(controller.runtimeState)")
                        .font(.system(size: 8).monospaced())
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 6)
        }
        .onAppear {
            // Автостарт — не треба тиснути Старт, щоб ловити жести.
            if !controller.isRunning { controller.start() }
        }
    }
}

#Preview {
    WatchContentView()
}
