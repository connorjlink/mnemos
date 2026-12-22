//
//  SettingsView.swift
//  mnemos
//
//  Created by Connor Link on 12/13/26.
//

import SwiftUI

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
