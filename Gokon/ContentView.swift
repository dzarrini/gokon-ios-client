//
//  ContentView.swift
//  Gokon
//
//  Created by Daniel Zarrini on 1/26/26.
//

import SwiftUI
import SwiftData


struct ContentView: View {
    @Query(sort: \User.name) private var users: [User]

    var body: some View {
        TabView {
            EventListView(currentUser: users.first)
                .tabItem {
                    Label("Events", systemImage: "calendar")
                }

            FriendListView()
                .tabItem {
                    Label("Friends", systemImage: "person.2")
                }

            if let currentUser = users.first {
                MyProfileView(user: currentUser)
                    .tabItem {
                        Label("My Profile", systemImage: "person.circle")
                    }
            } else {
                CreateFirstUserView()
                    .tabItem {
                        Label("My Profile", systemImage: "person.circle")
                    }
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(PreviewData.shared.container)
}
