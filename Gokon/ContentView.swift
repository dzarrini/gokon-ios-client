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
    @Query(sort: \User.name) private var users: [User]

    @State private var isSyncing = false
    @State private var syncError: String?
    @State private var showingSyncError = false
    @State private var hasCheckedAuth = false

    private let syncService = SyncService.shared

    var body: some View {
        ZStack {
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
            .disabled(isSyncing)

            if isSyncing {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                    Text("Syncing...")
                        .font(.headline)
                        .foregroundStyle(.white)
                }
            }
        }
        .task {
            await checkAuthAndSync()
        }
        .alert("Sync Error", isPresented: $showingSyncError) {
            Button("Retry") {
                Task {
                    await performSync()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(syncError ?? "Failed to sync data")
        }
    }

    private func checkAuthAndSync() async {
        guard !hasCheckedAuth else { return }
        hasCheckedAuth = true

        let isAuthenticated = await syncService.isAuthenticated()

        if isAuthenticated {
            await performSync()
        }
    }

    private func performSync() async {
        await MainActor.run {
            isSyncing = true
        }

        do {
            try await syncService.syncSnapshot(context: modelContext)
            await MainActor.run {
                isSyncing = false
            }
        } catch let error as APIError {
            await MainActor.run {
                isSyncing = false
                if error.shouldClearAuth {
                    // Token expired, user needs to re-authenticate
                    // The CreateFirstUserView will be shown since there's no local user
                } else if error.isRetryable {
                    syncError = error.localizedDescription
                    showingSyncError = true
                }
            }
        } catch {
            await MainActor.run {
                isSyncing = false
                syncError = "Failed to sync data. Please try again."
                showingSyncError = true
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(PreviewData.shared.container)
}
