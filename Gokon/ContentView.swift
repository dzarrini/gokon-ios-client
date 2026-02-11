//
//  ContentView.swift
//  Gokon
//
//  Created by Daniel Zarrini on 1/26/26.
//

import SwiftUI
import SwiftData


struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var allUsers: [User]
    
    private var currentUser: User? {
        guard let userUUID = AuthService.shared.getUserUUIDSync() else {
            return nil
        }
        return allUsers.first { $0.id == userUUID }
    }

    var body: some View {
        ZStack {
            TabView {
                EventListView(currentUser: currentUser)
                    .tabItem {
                        Label("Events", systemImage: "calendar")
                    }

                FriendListView(currentUser: currentUser)
                    .tabItem {
                        Label("Friends", systemImage: "person.2")
                    }

                if let currentUser {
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
}

#Preview {
    ContentView()
        .modelContainer(PreviewData.shared.container)
}
