//
//  FloatingCameraView.swift
//  DeepAir
//
//  Єдине плаваюче вікно: прев'ю камери (кінчик вказівного пальця) + статус
//  обох сенсорів (Watch / Палець) + остання дія. Усе тягається по екрану
//  як одне ціле (§user-feedback).
//

import SwiftUI
import AVFoundation

struct FloatingCameraView: View {
    let previewLayer: AVCaptureVideoPreviewLayer
    let fingerDetected: Bool
    let watchReachable: Bool
    let pendingWatch: GestureDirection?
    let pendingCamera: GestureDirection?
    let lastActionLabel: String?

    @State private var position: CGSize
    @State private var collapsed = false
    @GestureState private var dragOffset: CGSize = .zero

    init(previewLayer: AVCaptureVideoPreviewLayer,
         fingerDetected: Bool,
         watchReachable: Bool,
         pendingWatch: GestureDirection?,
         pendingCamera: GestureDirection?,
         lastActionLabel: String?,
         initialPosition: CGSize = CGSize(width: -14, height: 60)) {
        self.previewLayer = previewLayer
        self.fingerDetected = fingerDetected
        self.watchReachable = watchReachable
        self.pendingWatch = pendingWatch
        self.pendingCamera = pendingCamera
        self.lastActionLabel = lastActionLabel
        _position = State(initialValue: initialPosition)
    }

    var body: some View {
        VStack(spacing: 6) {
            header

            if !collapsed {
                cameraPreview
                sensorRow(icon: "applewatch", active: watchReachable,
                          on: "Watch ●", off: "Watch ○", pending: pendingWatch)
                sensorRow(icon: "hand.point.up.left.fill", active: fingerDetected,
                          on: "Палець ●", off: "Палець ○", pending: pendingCamera)
                if let lastActionLabel {
                    Text("✓ \(lastActionLabel)")
                        .font(.caption2.monospaced().bold())
                        .foregroundStyle(.green)
                }
            }
        }
        .padding(8)
        .frame(width: 130)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(radius: 6)
        .offset(x: position.width + dragOffset.width,
                y: position.height + dragOffset.height)
        .gesture(
            DragGesture()
                .updating($dragOffset) { value, state, _ in state = value.translation }
                .onEnded { value in
                    position.width += value.translation.width
                    position.height += value.translation.height
                }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "line.3.horizontal")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text("⌚+📷")
                .font(.caption2.bold())
            Spacer()
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { collapsed.toggle() }
            } label: {
                Image(systemName: collapsed ? "chevron.down" : "chevron.up")
                    .font(.caption2)
            }
            .buttonStyle(.plain)
        }
    }

    private var cameraPreview: some View {
        ZStack(alignment: .topTrailing) {
            CameraPreview(previewLayer: previewLayer)
                .frame(width: 114, height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(.white.opacity(0.3), lineWidth: 1)
                )
            Circle()
                .fill(fingerDetected ? Color.green : Color.red.opacity(0.7))
                .frame(width: 12, height: 12)
                .padding(6)
        }
    }

    private func sensorRow(icon: String, active: Bool,
                           on: String, off: String,
                           pending: GestureDirection?) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 10))
            Circle().fill(active ? Color.green : Color.secondary)
                .frame(width: 8, height: 8)
            Text(active ? on : off)
                .font(.system(size: 10))
                .foregroundStyle(active ? .green : .secondary)
            Spacer(minLength: 2)
            Text(pending?.label ?? "—")
                .font(.system(size: 10).monospaced())
                .foregroundStyle(pending == nil ? Color.secondary : Color.orange)
        }
    }
}

/// Прев'ю камери поверх шару AVCaptureVideoPreviewLayer.
struct CameraPreview: UIViewRepresentable {
    let previewLayer: AVCaptureVideoPreviewLayer

    func makeUIView(context: Context) -> PreviewHostView {
        let view = PreviewHostView()
        view.backgroundColor = .black
        previewLayer.removeFromSuperlayer()
        view.layer.addSublayer(previewLayer)
        view.hostedLayer = previewLayer
        return view
    }

    func updateUIView(_ uiView: PreviewHostView, context: Context) {
        uiView.setNeedsLayout()
    }

    final class PreviewHostView: UIView {
        var hostedLayer: AVCaptureVideoPreviewLayer?
        override func layoutSubviews() {
            super.layoutSubviews()
            hostedLayer?.frame = bounds
        }
    }
}
