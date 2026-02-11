import SwiftUI
import SwiftUI
import SwiftData

// MARK: - Auto-Sync View Modifier

struct AutoSyncModifier: ViewModifier {
    let userUUID: UUID
    let threshold: TimeInterval
    let silentFailure: Bool
    
    @Environment(\.modelContext) private var modelContext
    @StateObject private var syncService = SyncService.shared
    
    @State private var showError = false
    @State private var errorMessage = ""
    
    init(userUUID: UUID, threshold: TimeInterval = 300, silentFailure: Bool = true) {
        self.userUUID = userUUID
        self.threshold = threshold
        self.silentFailure = silentFailure
    }
    
    func body(content: Content) -> some View {
        content
            .task {
                await performAutoSync()
            }
            .alert("Sync Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
    }
    
    private func performAutoSync() async {
        guard syncService.shouldSync(threshold: threshold) else { return }
        
        do {
            try await syncService.syncSnapshot(userUUID: userUUID, context: modelContext)
        } catch {
            if !silentFailure {
                await MainActor.run {
                    if let apiError = error as? APIError {
                        errorMessage = apiError.localizedDescription
                    } else {
                        errorMessage = "Failed to sync data: \(error.localizedDescription)"
                    }
                    showError = true
                }
            } else {
                print("Auto-sync failed silently: \(error)")
            }
        }
    }
}

extension View {
    /// Automatically syncs data when the view appears if the last sync was beyond the threshold.
    ///
    /// - Parameters:
    ///   - userUUID: The UUID of the current user
    ///   - threshold: Time interval in seconds before a new sync is needed (default: 300 seconds / 5 minutes)
    ///   - silentFailure: If true, errors are logged but not shown to the user (default: true)
    func autoSync(userUUID: UUID, threshold: TimeInterval = 300, silentFailure: Bool = true) -> some View {
        modifier(AutoSyncModifier(userUUID: userUUID, threshold: threshold, silentFailure: silentFailure))
    }
}

// MARK: - Refresh Control for Sync

struct SyncRefreshModifier: ViewModifier {
    let userUUID: UUID
    
    @Environment(\.modelContext) private var modelContext
    @StateObject private var syncService = SyncService.shared
    
    @State private var showError = false
    @State private var errorMessage = ""
    
    func body(content: Content) -> some View {
        content
            .refreshable {
                await performRefreshSync()
            }
            .alert("Sync Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
    }
    
    private func performRefreshSync() async {
        do {
            try await syncService.syncSnapshot(userUUID: userUUID, context: modelContext)
        } catch {
            await MainActor.run {
                if let apiError = error as? APIError {
                    errorMessage = apiError.localizedDescription
                } else {
                    errorMessage = "Failed to sync data: \(error.localizedDescription)"
                }
                showError = true
            }
        }
    }
}

extension View {
    /// Adds pull-to-refresh sync functionality to the view.
    ///
    /// - Parameter userUUID: The UUID of the current user
    func syncRefreshable(userUUID: UUID) -> some View {
        modifier(SyncRefreshModifier(userUUID: userUUID))
    }
}

// MARK: - Combined Sync Toolbar

struct SyncToolbarModifier: ViewModifier {
    let userUUID: UUID
    let placement: ToolbarItemPlacement
    
    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: placement) {
                    SyncButton(userUUID: userUUID)
                }
            }
    }
}

extension View {
    /// Adds a sync button to the toolbar.
    ///
    /// - Parameters:
    ///   - userUUID: The UUID of the current user
    ///   - placement: The toolbar placement (default: .topBarTrailing)
    func syncToolbar(userUUID: UUID, placement: ToolbarItemPlacement = .topBarTrailing) -> some View {
        modifier(SyncToolbarModifier(userUUID: userUUID, placement: placement))
    }
}

// MARK: - Example Usage

#if DEBUG
struct SyncModifierExampleView: View {
    let currentUser: User
    
    var body: some View {
        NavigationStack {
            List {
                Text("Content here")
            }
            .navigationTitle("Example")
            // Auto-sync on appear (every 5 minutes)
            .autoSync(userUUID: currentUser.id)
            // Pull-to-refresh
            .syncRefreshable(userUUID: currentUser.id)
            // Sync button in toolbar
            .syncToolbar(userUUID: currentUser.id)
        }
    }
}

#Preview {
    SyncModifierExampleView(currentUser: PreviewData.shared.user2)
        .modelContainer(PreviewData.shared.container)
}
#endif
