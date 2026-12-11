//
//  OnboardingView.swift
//  DeepAir
//
//  Онбординг при першому запуску (§4A): два слайди — постав телефон /
//  відкрий Watch-апку або махай рукою перед камерою.
//

import SwiftUI

struct OnboardingView: View {
    var onFinish: () -> Void
    @State private var page = 0

    var body: some View {
        VStack(spacing: 24) {
            TabView(selection: $page) {
                slide(
                    icon: "iphone.gen3",
                    title: "Постав телефон вертикально",
                    text: "Встанови iPhone на підставку під кутом ~70°, екраном до себе. Руки вільні."
                )
                .tag(0)

                slide(
                    icon: "applewatch.radiowaves.left.and.right",
                    title: "Керуй жестами",
                    text: "Відкрий DeepAir на Apple Watch і флікай зап'ястком. Немає Watch — просто махай рукою перед камерою."
                )
                .tag(1)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            Button(action: onFinish) {
                Text(page == 0 ? "Далі" : "Почати")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .padding(.horizontal)
            .padding(.bottom)
        }
        .background(Color(.systemBackground))
    }

    private func slide(icon: String, title: String, text: String) -> some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 72))
                .foregroundStyle(Color.accentColor)
            Text(title)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text(text)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .padding()
    }
}
