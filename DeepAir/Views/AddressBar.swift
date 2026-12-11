//
//  AddressBar.swift
//  DeepAir
//
//  Адресний рядок + кнопки ←→⟳. Нормалізує ввід: схоже на URL → https://,
//  інакше → пошук Google (§3A.2).
//

import SwiftUI

struct AddressBar: View {
    @ObservedObject var web: WebViewModel
    @Binding var text: String

    /// Викликається, коли користувач підтвердив URL/запит.
    var onSubmit: (URL) -> Void

    @FocusState private var fieldFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Button {
                web.goBack()
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(!web.canGoBack)

            Button {
                web.goForward()
            } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(!web.canGoForward)

            HStack(spacing: 6) {
                Image(systemName: web.isLoading ? "arrow.triangle.2.circlepath" : "magnifyingglass")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                TextField("Адреса або пошук", text: $text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.webSearch)
                    .submitLabel(.go)
                    .focused($fieldFocused)
                    .onSubmit(submit)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            Button {
                web.reload()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func submit() {
        fieldFocused = false
        guard let url = AddressBar.normalizedURL(from: text) else { return }
        onSubmit(url)
    }

    /// Нормалізація вводу → URL. Схоже на URL → додаємо https://.
    /// Інакше → пошук Google.
    static func normalizedURL(from input: String) -> URL? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if looksLikeURL(trimmed) {
            var candidate = trimmed
            if !candidate.lowercased().hasPrefix("http://"),
               !candidate.lowercased().hasPrefix("https://") {
                candidate = "https://" + candidate
            }
            return URL(string: candidate)
        } else {
            let query = trimmed.addingPercentEncoding(
                withAllowedCharacters: .urlQueryAllowed
            ) ?? trimmed
            return URL(string: "https://www.google.com/search?q=\(query)")
        }
    }

    /// Евристика «схоже на URL»: має схему, або не містить пробілів і має крапку
    /// з валідним суфіксом домену, або це localhost.
    private static func looksLikeURL(_ string: String) -> Bool {
        let lower = string.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") { return true }
        if lower == "localhost" || lower.hasPrefix("localhost:") || lower.hasPrefix("localhost/") { return true }
        if string.contains(" ") { return false }

        // Має містити крапку з непорожнім текстом по обидва боки (домен.суфікс).
        guard let dotIndex = string.firstIndex(of: ".") else { return false }
        let host = string.split(separator: "/").first.map(String.init) ?? string
        guard let hostDot = host.lastIndex(of: ".") else { return false }
        let suffix = host[host.index(after: hostDot)...]
        _ = dotIndex
        return suffix.count >= 2 && suffix.allSatisfy { $0.isLetter }
    }
}
