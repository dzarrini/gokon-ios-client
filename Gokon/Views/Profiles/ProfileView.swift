import SwiftUI
import SwiftUI
import SwiftData

struct ProfileView: View {
    let currentUser: User?
    
    @Environment(\.modelContext) private var modelContext
    @StateObject private var syncService = SyncService.shared
    
    @State private var showingSyncError = false
    @State private var syncErrorMessage = ""
    
    var body: some View {
        NavigationStack {
            List {
                if let user = currentUser {
                    // Profile Section
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(user.name)
                                .font(.title2)
                                .bold()
                            
                            Text("\(user.age) • \(user.gender)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            
                            if !user.bio.isEmpty {
                                Text(user.bio)
                                    .font(.body)
                                    .padding(.top, 4)
                            }
                            
                            if !user.interests.isEmpty {
                                FlowLayout(spacing: 8) {
                                    ForEach(user.interests, id: \.self) { interest in
                                        Text(interest)
                                            .font(.caption)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(.blue.opacity(0.1))
                                            .foregroundStyle(.blue)
                                            .clipShape(Capsule())
                                    }
                                }
                                .padding(.top, 8)
                            }
                        }
                        .padding(.vertical, 8)
                    } header: {
                        Text("Profile")
                    }
                    
                    // Invite Code Section
                    Section {
                        HStack {
                            Text("Invite Code")
                            Spacer()
                            if let inviteCode = user.inviteCode {
                                Text(inviteCode)
                                    .fontDesign(.monospaced)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    
                    // Friends Section
                    Section {
                        NavigationLink(destination: FriendListView(currentUser: user)) {
                            HStack {
                                Label("Friends", systemImage: "person.2")
                                Spacer()
                                Text("\(user.friends.count)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    
                    // Events Section
                    Section {
                        NavigationLink {
                            EventListView(currentUser: user, filterType: .organized)
                        } label: {
                            HStack {
                                Label("Organized Events", systemImage: "calendar.badge.plus")
                                Spacer()
                                Text("\(user.organizedEvents.count)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        NavigationLink {
                            EventListView(currentUser: user, filterType: .participating)
                        } label: {
                            HStack {
                                Label("Participating Events", systemImage: "calendar")
                                Spacer()
                                Text("\(user.participatingEvents.count)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    
                    // Sync Section
                    Section {
                        SyncStatusView()
                        
                        Button {
                            performSync(userUUID: user.id)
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
                        Text("Last synced data will be shown here. Sync to get the latest information from the server.")
                    }
                }
            }
            .navigationTitle("Profile")
            .toolbar {
                if let user = currentUser {
                    ToolbarItem(placement: .topBarTrailing) {
                        SyncButton(userUUID: user.id)
                    }
                }
            }
            .alert("Sync Failed", isPresented: $showingSyncError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(syncErrorMessage)
            }
            .task {
                // Auto-sync on view appear if needed
                if let user = currentUser, syncService.shouldSync() {
                    await performInitialSync(userUUID: user.id)
                }
            }
        }
    }
    
    private func performSync(userUUID: UUID) {
        Task {
            do {
                try await syncService.syncSnapshot(userUUID: userUUID, context: modelContext)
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
    
    private func performInitialSync(userUUID: UUID) async {
        do {
            try await syncService.syncSnapshot(userUUID: userUUID, context: modelContext)
        } catch {
            // Silently fail for auto-sync on appear
            print("Auto-sync failed: \(error)")
        }
    }
}

#Preview {
    ProfileView(currentUser: PreviewData.shared.user2)
        .modelContainer(PreviewData.shared.container)
}
