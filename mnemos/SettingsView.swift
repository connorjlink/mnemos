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
                VStack(alignment: .leading, spacing: 24) {
                    
                    header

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
                .padding(24)
                .frame(maxWidth: 650)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("General")
        }
    }

    private var header: some View {
        HStack(spacing: 16) {

            Image(systemName: "gear")
                .font(.system(size: 34))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(
                    Color.gray.gradient,
                    in: RoundedRectangle(cornerRadius: 14)
                )

            VStack(alignment: .leading, spacing: 5) {
                Text("Settings")
                    .font(.title2)
                    .fontWeight(.semibold)
                Text("Manage Mnemos application settings.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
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
        Form {
            Section {
                Toggle("Enable \(title)", isOn: $enabled)
            } header: {
                Text(title)
            } footer: {
                Text(description)
            }
        }
        .formStyle(.grouped)
        .navigationTitle(title)
        .frame(maxWidth: 600)
    }
}

#Preview {
    SettingsView()
}
