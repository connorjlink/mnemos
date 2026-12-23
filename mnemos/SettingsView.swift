//
//  SettingsView.swift
//  mnemos
//
//  Created by Connor Link on 12/13/26.
//

import SwiftUI
import AVFoundation

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                PageContent {
                    PageHeaderCard(
                        icon: "gear",
                        title: "Settings",
                        subtitle: "Manage Mnemos application settings.",
                        iconColor: .gray
                    )

                    settingsSection(
                        title: "Information",
                        items: [
                            ("About", "Application information.")
                        ]
                    )
                    
                    settingsSection(
                        title: "Interface",
                        items: [
                            ("Appearance", "Choose your preferred appearance."),
                        ]
                    )

                    SpeechSettingsSection()

                    settingsSection(
                        title: "System",
                        items: [
                            ("Storage", "Manage application storage."),
                            ("Synchronization", "Configure synchronization preferences."),
                        ]
                    )
                }
            }
            .navigationTitle("General")
        }
    }

    private func settingsSection(
        title: String,
        items: [(String, String)]
    ) -> some View {

        VStack(alignment: .leading, spacing: 8) {

            Text(title)
                .font(.headline)
                .padding(.leading, 4)

            VStack(spacing: 0) {

                ForEach(Array(items.enumerated()), id: \.offset) {
                    index, item in

                    NavigationLink {
                        SettingDetailView(
                            title: item.0,
                            description: item.1
                        )
                    } label: {
                        HStack {
                            Text(item.0)
                                .foregroundStyle(.primary)

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if index != items.count - 1 {
                        Divider()
                            .padding(.horizontal, 16)
                    }
                }
            }
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(.quaternary, lineWidth: 1)
            }
        }
    }
}

private struct SpeechSettingsSection: View {
    @AppStorage("speech.frontLanguage") private var frontLanguage = ""
    @AppStorage("speech.backLanguage") private var backLanguage = ""

    private var installedLanguages: [SpeechLanguageOption] {
        SpeechLanguageOptions.installed
    }

    var body: some View {
        PageSectionCard(
            title: "Speech",
            footer: "Choose the installed system voice language for each side of a card."
        ) {
            if installedLanguages.isEmpty {
                Text("No speech languages are installed.")
                    .foregroundStyle(.secondary)
            } else {
                Picker("Front Language", selection: languageSelection(for: $frontLanguage)) {
                    ForEach(installedLanguages) { language in
                        Text(language.name).tag(language.identifier)
                    }
                }
                .pickerStyle(.menu)

                Divider()

                Picker("Back Language", selection: languageSelection(for: $backLanguage)) {
                    ForEach(installedLanguages) { language in
                        Text(language.name).tag(language.identifier)
                    }
                }
                .pickerStyle(.menu)
            }
        }
    }

    private func languageSelection(for storedLanguage: Binding<String>) -> Binding<String> {
        Binding(
            get: {
                SpeechLanguageOptions.selectedIdentifier(
                    storedIdentifier: storedLanguage.wrappedValue,
                    from: installedLanguages
                )
            },
            set: { storedLanguage.wrappedValue = $0 }
        )
    }
}

struct SpeechLanguageOption: Identifiable {
    let identifier: String
    let name: String

    var id: String { identifier }
}

enum SpeechLanguageOptions {
    static var installed: [SpeechLanguageOption] {
        let identifiers = Set(AVSpeechSynthesisVoice.speechVoices().map(\.language))
        return identifiers
            .map { identifier in
                SpeechLanguageOption(
                    identifier: identifier,
                    name: Locale.current.localizedString(forIdentifier: identifier) ?? identifier
                )
            }
            .sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
    }

    static func selectedIdentifier(
        storedIdentifier: String,
        from options: [SpeechLanguageOption]
    ) -> String {
        guard !options.isEmpty else { return "" }
        if options.contains(where: { $0.identifier == storedIdentifier }) {
            return storedIdentifier
        }

        for preferredLanguage in Locale.preferredLanguages {
            if options.contains(where: { $0.identifier == preferredLanguage }) {
                return preferredLanguage
            }

            let languageCode = preferredLanguage
                .replacingOccurrences(of: "_", with: "-")
                .split(separator: "-")
                .first
            if let option = options.first(where: {
                $0.identifier
                    .replacingOccurrences(of: "_", with: "-")
                    .split(separator: "-")
                    .first == languageCode
            }) {
                return option.identifier
            }
        }

        return options[0].identifier
    }
}

struct SettingDetailView: View {

    let title: String
    let description: String

    @State private var enabled = true

    var body: some View {
        ScrollView {
            PageContent {
                PageSectionCard(title: title, footer: description) {
                    Toggle("Enable \(title)", isOn: $enabled)
                }
            }
        }
        .navigationTitle(title)
    }
}

#Preview {
    SettingsView()
}
