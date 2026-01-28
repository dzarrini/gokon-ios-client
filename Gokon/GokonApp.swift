//
//  GokonApp.swift
//  Gokon
//
//  Created by Daniel Zarrini on 1/26/26.
//

import SwiftUI
import SwiftData

@main
struct GokonApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [User.self, Event.self, EventResponse.self])
    }
}
