# Snapshot Sync Implementation Guide

This document explains how to use the snapshot sync feature to synchronize user data with the server.

## Overview

The snapshot sync feature allows users to fetch their complete profile data from the server, including:
- Profile information (name, age, gender, bio, interests)
- Friends list
- Organized events
- Participating events

## API Endpoint

**Endpoint:** `GET /snapshot/<uuid>`

**Response Format:**
```json
{
  "profile": { "uuid": "...", "name": "...", ... },
  "friends": [ { "uuid": "...", "name": "...", ... }, ... ],
  "organizedEvents": [ { "uuid": "...", "name": "...", "eventDate": "...", ... }, ... ],
  "participatingEvents": [ { "uuid": "...", "name": "...", "eventDate": "...", ... }, ... ]
}
```

## Components

### 1. SyncService

The `SyncService` is a singleton that manages snapshot syncing across the app.

**Key Features:**
- Tracks sync status (`isSyncing`)
- Records last sync date
- Handles sync errors
- Provides `shouldSync()` method to check if sync is needed

**Usage:**
```swift
@StateObject private var syncService = SyncService.shared

// Perform sync
Task {
    try await syncService.syncSnapshot(userUUID: userUUID, context: modelContext)
}

// Check if sync is needed
if syncService.shouldSync() {
    // Perform sync
}
```

### 2. SyncButton

A reusable SwiftUI button component that triggers a sync operation.

**Features:**
- Shows progress indicator during sync
- Disables itself during sync
- Displays error alerts if sync fails

**Usage:**
```swift
// In toolbar
.toolbar {
    ToolbarItem(placement: .topBarTrailing) {
        SyncButton(userUUID: currentUser.id)
    }
}
```

### 3. SyncStatusView

A view that displays the current sync status.

**Features:**
- Shows "Syncing..." with progress indicator during sync
- Displays last sync time when synced
- Shows "Not synced" if never synced

**Usage:**
```swift
Section {
    SyncStatusView()
} header: {
    Text("Data Sync")
}
```

## Integration Examples

### Manual Sync in Any View

```swift
struct MyView: View {
    let currentUser: User
    
    @Environment(\.modelContext) private var modelContext
    @StateObject private var syncService = SyncService.shared
    
    var body: some View {
        VStack {
            Button("Sync Now") {
                performSync()
            }
            .disabled(syncService.isSyncing)
        }
    }
    
    private func performSync() {
        Task {
            do {
                try await syncService.syncSnapshot(
                    userUUID: currentUser.id,
                    context: modelContext
                )
            } catch {
                // Handle error
                print("Sync failed: \\(error)")
            }
        }
    }
}
```

### Auto-Sync on View Appear

```swift
struct MyView: View {
    let currentUser: User
    
    @Environment(\.modelContext) private var modelContext
    @StateObject private var syncService = SyncService.shared
    
    var body: some View {
        VStack {
            // Your content
        }
        .task {
            // Auto-sync if needed (last sync > 5 minutes ago)
            if syncService.shouldSync() {
                try? await syncService.syncSnapshot(
                    userUUID: currentUser.id,
                    context: modelContext
                )
            }
        }
    }
}
```

### Periodic Background Sync

```swift
struct MyView: View {
    let currentUser: User
    
    @Environment(\.modelContext) private var modelContext
    @StateObject private var syncService = SyncService.shared
    
    var body: some View {
        VStack {
            // Your content
        }
        .onReceive(Timer.publish(every: 300, on: .main, in: .common).autoconnect()) { _ in
            // Sync every 5 minutes
            if syncService.shouldSync(threshold: 300) {
                Task {
                    try? await syncService.syncSnapshot(
                        userUUID: currentUser.id,
                        context: modelContext
                    )
                }
            }
        }
    }
}
```

## Updated Views

The following views have been updated to include sync functionality:

### FriendListView
- Added `SyncButton` in toolbar
- Users can sync their friends list with the server

### EventListView
- Added `SyncButton` in toolbar
- Added support for filtering by organized/participating events
- Users can sync events with the server

### ProfileView (New)
- Complete profile view with sync status
- Manual sync button
- Auto-sync on view appear
- Displays friends count, organized events count, and participating events count

## Data Synchronization Flow

1. **Fetch Snapshot**: Call `GET /snapshot/<uuid>` endpoint
2. **Parse Response**: Decode JSON response into `SnapshotResponse` model
3. **Sync to SwiftData**: 
   - Update or create User models from UserDTO
   - Update or create Event models from EventDTO
   - Establish relationships between models
   - Save context

4. **Update UI**: SwiftUI automatically updates due to `@Query` property wrappers

## Error Handling

The sync system handles various error scenarios:

- **Offline**: Displays "You appear to be offline" message
- **Unauthorized**: Session expired, user needs to re-authenticate
- **Server Error**: Temporary server issues, retry possible
- **Decoding Error**: Response format mismatch

## Best Practices

1. **Don't Over-Sync**: Use `shouldSync()` to avoid unnecessary API calls
2. **Silent Auto-Sync**: Let auto-sync fail silently on view appear
3. **User-Initiated Sync**: Show error alerts for manual sync operations
4. **Loading States**: Use `syncService.isSyncing` to show progress indicators
5. **Context Injection**: Always pass `modelContext` from the environment

## Testing

Preview example with sync:
```swift
#Preview {
    ProfileView(currentUser: PreviewData.shared.user2)
        .modelContainer(PreviewData.shared.container)
}
```

## Future Enhancements

Consider these improvements:
- Push notifications for real-time updates
- Conflict resolution for offline changes
- Incremental sync (only changed data)
- Background refresh capability
- Sync indicators in list rows
