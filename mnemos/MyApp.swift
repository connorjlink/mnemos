//
//  MyApp.swift
//  mnemos
//
//  Created by Connor Link on 12/13/26.
//

import SwiftUI
import SwiftData

@main struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [StudyDeck.self, StudyCard.self])
    }
}
