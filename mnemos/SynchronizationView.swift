//
//  SynchronizationView.swift
//  mnemos
//
//  Created by Connor Link on 12/13/26.
//

import SwiftUI

enum Synchronizationtatus: Equatable {
    case idle
    case syncing(phase: String)
    case completed(Date)
    case failed(String)
}

struct Synchronizationetrics {
    var added: Int = 0
    var deleted: Int = 0
    var reviewed: Int = 0
}

struct SynchronizationView: View {
    
    @State private var isShowingLogin = false
    @State private var isLoggedIn = false
    @State private var loginEmail: String? = nil
    @State private var loginPassword: String? = nil
    @State private var isShowingSignOutConfirmation = false
    
    @State private var syncStatus: Synchronizationtatus = .idle
    @State private var metrics = Synchronizationetrics(added: 42, deleted: 3, reviewed: 128)
    @State private var syncProgress: Double = 0.0
    @State private var syncTask: Task<Void, Never>? = nil

    var body: some View {
        Group {
            if !isLoggedIn {
                unauthenticatedView
            } else {
                authenticatedView
            }
        }
        .navigationTitle("Synchronization")
        .sheet(isPresented: $isShowingLogin) {
            LoginSheet(
                onSuccess: { email, password in
                    withAnimation {
                        isLoggedIn = true
                        loginEmail = email
                        loginPassword = password
                    }
                },
                onFailure: { error in
                    // TODO: tbd on how to handle login error state here
                }
            )
        }
        .confirmationDialog(
            "Sign Out?",
            isPresented: $isShowingSignOutConfirmation,
            titleVisibility: .visible
        ) {
            Button("Sign Out", role: .destructive) {
                signOut()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your local study progress will remain on this device, but automatic syncing with the cloud will pause until you sign back in.")
        }
    }
    
    private var unauthenticatedView: some View {
        ScrollView {
            PageContent {
                PageHeaderCard(
                    icon: "arrow.triangle.2.circlepath.icloud",
                    title: "Synchronization",
                    subtitle: "Connect to AnkiWeb to keep your decks and study progress up to date.",
                    iconColor: .blue
                )

                VStack(spacing: 12) {
                    Button {
                        isShowingLogin = true
                    } label: {
                        Text("Sign In")
                            .frame(minWidth: 180)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    #if DEBUG
                    Button("Preview Signed-In State") {
                        isLoggedIn = true
                        loginEmail = "connor@example.com"
                        syncStatus = .completed(Date().addingTimeInterval(-3600))
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    #endif
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
    
    private var authenticatedView: some View {
        ScrollView {
            PageContent {
                PageSectionCard(
                    title: "Cloud Synchronization",
                    footer: "Synchronizes deck structures and scheduling metadata without support for media files."
                ) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            statusIcon

                            VStack(alignment: .leading, spacing: 2) {
                                Text(statusTitle)
                                    .font(.headline)
                                Text(statusSubtitle)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            syncActionButton
                        }

                        if case .syncing = syncStatus {
                            ProgressView(value: syncProgress, total: 1.0)
                                .progressViewStyle(.linear)
                                .tint(.accentColor)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                }

                PageSectionCard(title: "Last Synchronization Activity") {
                    VStack(spacing: 0) {
                        MetricRow(
                            icon: "arrow.down.circle.fill",
                            iconColor: .blue,
                            title: "Cards Added",
                            count: metrics.added
                        )

                        Divider()

                        MetricRow(
                            icon: "arrow.up.circle.fill",
                            iconColor: .green,
                            title: "Reviews Uploaded",
                            count: metrics.reviewed
                        )

                        Divider()

                        MetricRow(
                            icon: "trash.circle.fill",
                            iconColor: .orange,
                            title: "Cards Removed",
                            count: metrics.deleted
                        )
                    }
                }

                PageSectionCard(title: "Account") {
                    HStack(spacing: 10) {
                        Image(systemName: "person.crop.circle")
                            .foregroundStyle(.secondary)

                        Text("Signed-in Account")

                        Spacer()

                        Text(loginEmail ?? "Unknown Account")
                            .foregroundStyle(.secondary)
                    }

                    Divider()

                    Button(role: .destructive) {
                        isShowingSignOutConfirmation = true
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch syncStatus {
        case .idle:
            Image(systemName: "icloud")
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 32)
        case .syncing:
            Image(systemName: "arrow.triangle.2.circlepath.icloud")
                .font(.title2)
                .foregroundStyle(Color.accentColor)
                .symbolEffect(.pulse, isActive: true)
                .frame(width: 32)
        case .completed:
            Image(systemName: "checkmark.icloud.fill")
                .font(.title2)
                .foregroundStyle(.green)
                .frame(width: 32)
        case .failed:
            Image(systemName: "exclamationmark.icloud.fill")
                .font(.title2)
                .foregroundStyle(.red)
                .frame(width: 32)
        }
    }
    
    private var statusTitle: String {
        switch syncStatus {
        case .idle:
            return "Ready to Synchronize"
        case .syncing:
            return "Synchronizing..."
        case .completed:
            return "Collection Up to Date"
        case .failed:
            return "Synchronization Failed"
        }
    }
    
    private var statusSubtitle: String {
        switch syncStatus {
        case .idle:
            return "Tap Synchronize Now to check for updates"
        case .syncing(let phase):
            return phase
        case .completed(let date):
            return "Last synchronized \(date.formatted(.relative(presentation: .named)))"
        case .failed(let message):
            return message
        }
    }
    
    @ViewBuilder
    private var syncActionButton: some View {
        if case .syncing = syncStatus {
            Button("Cancel", role: .cancel) {
                cancelSynchronization()
            }
            .buttonStyle(.bordered)
        } else {
            Button {
                startStubbedSynchronization()
            } label: {
                Label("Synchronize Now", systemImage: "arrow.triangle.2.circlepath")
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut("s", modifiers: .command)
        }
    }
    
    private func startStubbedSynchronization() {
        syncTask?.cancel()
        syncProgress = 0.0
        
        syncTask = Task {
            withAnimation {
                syncStatus = .syncing(phase: "Connecting to the cloud...")
            }
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            
            withAnimation {
                syncProgress = 0.35
                syncStatus = .syncing(phase: "Uploading review logs...")
            }
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            
            withAnimation {
                syncProgress = 0.75
                syncStatus = .syncing(phase: "Downloading card updates...")
            }
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            
            withAnimation {
                syncProgress = 1.0
                metrics = Synchronizationetrics(
                    added: Int.random(in: 0...15),
                    deleted: Int.random(in: 0...3),
                    reviewed: Int.random(in: 12...85),
                )
                syncStatus = .completed(Date())
            }
        }
    }
    
    private func cancelSynchronization() {
        syncTask?.cancel()
        withAnimation {
            syncStatus = .idle
            syncProgress = 0.0
        }
    }
    
    private func signOut() {
        syncTask?.cancel()
        isLoggedIn = false
        loginEmail = nil
        loginPassword = nil
        syncStatus = .idle
    }
}

private struct MetricRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let count: Int
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: 32, height: 32)
                .background(iconColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))

            Text(title)
                .foregroundStyle(.primary)

            Spacer(minLength: 12)

            Text("\(count)")
                .font(.body.monospacedDigit().weight(.semibold))
                .foregroundStyle(count > 0 ? iconColor : .secondary)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }
}

#Preview {
    NavigationStack {
        SynchronizationView()
    }
}
