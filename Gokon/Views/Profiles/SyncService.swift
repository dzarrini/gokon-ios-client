import Foundation
import SwiftData
import Combine

@MainActor
class SyncService: ObservableObject {
    static let shared = SyncService()
    
    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    @Published var syncError: Error?
    
    private let userRepository = UserRepository()
    
    private init() {}
    
    /// Performs a full snapshot sync from the server
    func syncSnapshot(userUUID: UUID, context: ModelContext) async throws {
        isSyncing = true
        syncError = nil
        
        defer {
            isSyncing = false
        }
        
        do {
            // Fetch the snapshot from the server
            let snapshot = try await userRepository.getSnapshot(uuid: userUUID)
            
            // Sync the data to SwiftData
            try await userRepository.syncSnapshotToSwiftData(
                snapshot: snapshot,
                currentUserUUID: userUUID,
                context: context
            )
            
            // Update last sync date
            lastSyncDate = Date()
            
        } catch {
            syncError = error
            throw error
        }
    }
    
    /// Check if a sync is needed (e.g., last sync was more than 5 minutes ago)
    func shouldSync(threshold: TimeInterval = 300) -> Bool {
        guard let lastSync = lastSyncDate else {
            return true // Never synced
        }
        return Date().timeIntervalSince(lastSync) > threshold
    }
}
