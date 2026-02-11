import SwiftUI
import SwiftUI
import SwiftData

/// Example main app view demonstrating how to integrate snapshot sync
/// across multiple tabs and views.
struct MainAppView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var users: [User]
    
    @StateObject private var syncService = SyncService.shared
    
    // Get the current user (in a real app, this would come from AuthService)
    private var currentUser: User? {
        users.first // Replace with actual current user logic
    }
    
    var body: some View {
        if let currentUser = currentUser {
            TabView {
                // Events Tab
                EventListView(currentUser: currentUser)
                    .tabItem {
                        Label("Events", systemImage: "calendar")
                    }
                    .autoSync(userUUID: currentUser.id, threshold: 300) // Auto-sync every 5 min
                
                // Friends Tab
                FriendListView(currentUser: currentUser)
                    .tabItem {
                        Label("Friends", systemImage: "person.2")
                    }
                    .autoSync(userUUID: currentUser.id, threshold: 300)
                
                // Profile Tab
                ProfileView(currentUser: currentUser)
                    .tabItem {
                        Label("Profile", systemImage: "person.circle")
                    }
            }
            .onAppear {
                // Sync on app launch if needed
                if syncService.shouldSync(threshold: 300) {
                    Task {
                        try? await syncService.syncSnapshot(
                            userUUID: currentUser.id,
                            context: modelContext
                        )
                    }
                }
            }
        } else {
            // Show onboarding/login view
            Text("No user found")
        }
    }
}

// MARK: - Alternative: NavigationStack-Based App

struct NavigationBasedApp: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var users: [User]
    
    private var currentUser: User? {
        users.first
    }
    
    var body: some View {
        if let currentUser = currentUser {
            NavigationStack {
                List {
                    Section {
                        NavigationLink {
                            EventListView(currentUser: currentUser)
                        } label: {
                            HStack {
                                Label("Events", systemImage: "calendar")
                                Spacer()
                                Text("\(currentUser.organizedEvents.count + currentUser.participatingEvents.count)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        NavigationLink {
                            FriendListView(currentUser: currentUser)
                        } label: {
                            HStack {
                                Label("Friends", systemImage: "person.2")
                                Spacer()
                                Text("\(currentUser.friends.count)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    
                    Section {
                        SyncStatusView()
                        
                        Button {
                            performSync()
                        } label: {
                            Label("Sync Now", systemImage: "arrow.clockwise")
                        }
                    } header: {
                        Text("Data Sync")
                    }
                }
                .navigationTitle("Home")
                .syncToolbar(userUUID: currentUser.id)
                .autoSync(userUUID: currentUser.id)
            }
        } else {
            Text("No user found")
        }
    }
    
    private func performSync() {
        guard let currentUser = currentUser else { return }
        
        Task {
            do {
                try await SyncService.shared.syncSnapshot(
                    userUUID: currentUser.id,
                    context: modelContext
                )
            } catch {
                print("Sync failed: \(error)")
            }
        }
    }
}

// MARK: - Settings View with Sync Options

struct SettingsView: View {
    let currentUser: User
    
    @Environment(\.modelContext) private var modelContext
    @StateObject private var syncService = SyncService.shared
    
    @AppStorage("autoSyncEnabled") private var autoSyncEnabled = true
    @AppStorage("syncThreshold") private var syncThreshold = 300.0 // seconds
    
    @State private var showingSyncError = false
    @State private var syncErrorMessage = ""
    
    var body: some View {
        NavigationStack {
            Form {
                // Profile Section
                Section {
                    HStack {
                        Text("Name")
                        Spacer()
                        Text(currentUser.name)
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Invite Code")
                        Spacer()
                        if let inviteCode = currentUser.inviteCode {
                            Text(inviteCode)
                                .fontDesign(.monospaced)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Profile")
                }
                
                // Sync Settings
                Section {
                    Toggle("Auto-Sync", isOn: $autoSyncEnabled)
                    
                    Picker("Sync Frequency", selection: $syncThreshold) {
                        Text("1 minute").tag(60.0)
                        Text("5 minutes").tag(300.0)
                        Text("15 minutes").tag(900.0)
                        Text("30 minutes").tag(1800.0)
                        Text("1 hour").tag(3600.0)
                    }
                    .disabled(!autoSyncEnabled)
                    
                    SyncStatusView()
                    
                    Button {
                        performSync()
                    } label: {
                        HStack {
                            Label("Sync Now", systemImage: "arrow.clockwise")
                            Spacer()
                            if syncService.isSyncing {
                                ProgressView()
                                    .controlSize(.small)
                            }
                        }
                    }
                    .disabled(syncService.isSyncing)
                } header: {
                    Text("Data Sync")
                } footer: {
                    if let lastSync = syncService.lastSyncDate {
                        Text("Last synced \(lastSync.formatted(.relative(presentation: .numeric)))")
                    } else {
                        Text("Your data has not been synced yet. Tap 'Sync Now' to sync.")
                    }
                }
                
                // Statistics
                Section {
                    HStack {
                        Label("Friends", systemImage: "person.2")
                        Spacer()
                        Text("\(currentUser.friends.count)")
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Label("Organized Events", systemImage: "calendar.badge.plus")
                        Spacer()
                        Text("\(currentUser.organizedEvents.count)")
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Label("Participating Events", systemImage: "calendar")
                        Spacer()
                        Text("\(currentUser.participatingEvents.count)")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Statistics")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    SyncButton(userUUID: currentUser.id)
                }
            }
            .alert("Sync Error", isPresented: $showingSyncError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(syncErrorMessage)
            }
            .task {
                if autoSyncEnabled && syncService.shouldSync(threshold: syncThreshold) {
                    try? await syncService.syncSnapshot(
                        userUUID: currentUser.id,
                        context: modelContext
                    )
                }
            }
        }
    }
    
    private func performSync() {
        Task {
            do {
                try await syncService.syncSnapshot(
                    userUUID: currentUser.id,
                    context: modelContext
                )
            } catch let error as APIError {
                await MainActor.run {
                    syncErrorMessage = error.localizedDescription
                    showingSyncError = true
                }
            } catch {
                await MainActor.run {
                    syncErrorMessage = "Failed to sync data. Please try again."
                    showingSyncError = true
                }
            }
        }
    }
}

// MARK: - Previews

#Preview("Tab-Based App") {
    MainAppView()
        .modelContainer(PreviewData.shared.container)
}

#Preview("Navigation-Based App") {
    NavigationBasedApp()
        .modelContainer(PreviewData.shared.container)
}

#Preview("Settings View") {
    SettingsView(currentUser: PreviewData.shared.user2)
        .modelContainer(PreviewData.shared.container)
}
