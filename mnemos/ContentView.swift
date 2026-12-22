//
//  ContentView.swift
//  mnemos
//
//  Created by Connor Link on 12/13/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var selection: SidebarItem? = .home

    var body: some View {
        NavigationSplitView {
            List(SidebarItem.allCases, selection: $selection) { item in
                Label(item.title, systemImage: item.icon)
            }
            .listStyle(.sidebar)
            .navigationTitle("Mnemos")
        } detail: {
            if let selection {
                ContentDetailView(item: selection)
            } else {
                ContentUnavailableView(
                    "Select an Item",
                    systemImage: "sidebar.left"
                )
            }
        }
        .navigationSplitViewStyle(.balanced)
    }
}

enum SidebarItem: String, CaseIterable, Identifiable {
    case home
    case synchronization
    case settings

    var id: Self { self }

    var title: String {
        switch self {
        case .home: "Home"
        case .synchronization: "Synchronization"
        case .settings: "Settings"
        }
    }

    var icon: String {
        switch self {
        case .home: "house"
        case .synchronization: "arrow.trianglehead.2.clockwise.rotate.90.page.on.clipboard"
        case .settings: "gear"
        }
    }
}

struct ContentDetailView: View {
    let item: SidebarItem

    var body: some View {
        switch (item) {
        case .home: HomeView()
        case .synchronization: SynchronizationView()
        case .settings: SettingsView()
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [StudyDeck.self, StudyCard.self], inMemory: true)
}
