import SwiftUI
import SwiftUI
import SwiftData

struct SyncButton: View {
    let userUUID: UUID
    
    @Environment(\.modelContext) private var modelContext
    @StateObject private var syncService = SyncService.shared
    
    @State private var showingSyncError = false
    @State private var syncErrorMessage = ""
    
    var body: some View {
        Button {
            performSync()
        } label: {
            if syncService.isSyncing {
                ProgressView()
                    .controlSize(.small)
            } else {
                Label("Sync", systemImage: "arrow.clockwise")
            }
        }
        .disabled(syncService.isSyncing)
        .alert("Sync Failed", isPresented: $showingSyncError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(syncErrorMessage)
        }
    }
    
    private func performSync() {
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
}

// MARK: - Sync Status View

struct SyncStatusView: View {
    @StateObject private var syncService = SyncService.shared
    
    var body: some View {
        HStack(spacing: 8) {
            if syncService.isSyncing {
                ProgressView()
                    .controlSize(.small)
                Text("Syncing...")
            } else if let lastSync = syncService.lastSyncDate {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("Synced \(lastSync.formatted(.relative(presentation: .numeric)))")
            } else {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.orange)
                Text("Not synced")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

#Preview {
    SyncButton(userUUID: UUID())
        .modelContainer(for: [User.self, Event.self])
}

#Preview("Status View") {
    SyncStatusView()
}
