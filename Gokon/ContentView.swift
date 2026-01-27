//
//  ContentView.swift
//  Gokon
//
//  Created by Daniel Zarrini on 1/26/26.
//

import SwiftUI
import SwiftData


struct ContentView: View {
    var body: some View {
        TabView {
            EventListView()
                .tabItem {
                    Label("Events", systemImage: "calendar")
                }

            ProfileListView()
                .tabItem {
                    Label("Profiles", systemImage: "person.2")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
    }
}

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            Text("Settings")
                .navigationTitle("Settings")
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(PreviewData.shared.container)
}
