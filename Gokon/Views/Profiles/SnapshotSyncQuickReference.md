# Snapshot Sync - Quick Reference

## 🚀 Quick Start

### Method 1: Using View Modifiers (Recommended)

```swift
import SwiftUI
import SwiftData

struct MyView: View {
    let currentUser: User
    
    var body: some View {
        NavigationStack {
            List {
                // Your content
            }
            .navigationTitle("My View")
            // Auto-sync on appear + pull-to-refresh + toolbar button
            .autoSync(userUUID: currentUser.id)
            .syncRefreshable(userUUID: currentUser.id)
            .syncToolbar(userUUID: currentUser.id)
        }
    }
}
```

### Method 2: Using Individual Components

```swift
import SwiftUI
import SwiftData

struct MyView: View {
    let currentUser: User
    
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        NavigationStack {
            List {
                // Your content
            }
            .navigationTitle("My View")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    SyncButton(userUUID: currentUser.id)
                }
            }
            .refreshable {
                try? await SyncService.shared.syncSnapshot(
                    userUUID: currentUser.id,
                    context: modelContext
                )
            }
        }
    }
}
```

### Method 3: Manual Sync with Custom Button

```swift
import SwiftUI
import SwiftData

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
            
            if syncService.isSyncing {
                ProgressView("Syncing...")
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
            } catch {
                print("Sync failed: \(error)")
            }
        }
    }
}
```

## 📋 Component Reference

### SyncButton
Pre-built button with loading state and error handling.

```swift
SyncButton(userUUID: currentUser.id)
```

### SyncStatusView
Shows current sync status with visual indicator.

```swift
SyncStatusView()
```

### SyncService
Core service managing sync operations.

```swift
@StateObject private var syncService = SyncService.shared

// Check if sync needed (default: 5 minutes)
if syncService.shouldSync() {
    // Perform sync
}

// Perform sync
try await syncService.syncSnapshot(
    userUUID: userUUID,
    context: modelContext
)

// Access state
syncService.isSyncing      // Bool
syncService.lastSyncDate   // Date?
syncService.syncError      // Error?
```

## 🎨 View Modifiers

### .autoSync()
Auto-syncs when view appears if threshold exceeded.

```swift
.autoSync(
    userUUID: currentUser.id,
    threshold: 300,           // 5 minutes (default)
    silentFailure: true       // Don't show errors (default)
)
```

### .syncRefreshable()
Adds pull-to-refresh sync.

```swift
.syncRefreshable(userUUID: currentUser.id)
```

### .syncToolbar()
Adds sync button to toolbar.

```swift
.syncToolbar(
    userUUID: currentUser.id,
    placement: .topBarTrailing  // default
)
```

## 💡 Common Patterns

### Pattern 1: Complete Sync Setup (One-Liner)

```swift
NavigationStack {
    MyContentView()
}
.autoSync(userUUID: user.id)
.syncRefreshable(userUUID: user.id)
.syncToolbar(userUUID: user.id)
```

### Pattern 2: Sync Status Display

```swift
Section {
    SyncStatusView()
    
    Button {
        performSync()
    } label: {
        Label("Sync Now", systemImage: "arrow.clockwise")
    }
} header: {
    Text("Sync Status")
}
```

### Pattern 3: Conditional Sync on Navigation

```swift
NavigationLink(destination: DetailView()) {
    Text("View Details")
}
.onAppear {
    if syncService.shouldSync(threshold: 60) { // 1 minute
        Task {
            try? await syncService.syncSnapshot(
                userUUID: user.id,
                context: modelContext
            )
        }
    }
}
```

### Pattern 4: Background Periodic Sync

```swift
.onReceive(Timer.publish(every: 300, on: .main, in: .common).autoconnect()) { _ in
    if syncService.shouldSync() {
        Task {
            try? await syncService.syncSnapshot(
                userUUID: user.id,
                context: modelContext
            )
        }
    }
}
```

## ⚡ Performance Tips

1. **Use Auto-Sync with Threshold**: Prevents excessive API calls
   ```swift
   .autoSync(userUUID: user.id, threshold: 300) // Only sync if > 5 min
   ```

2. **Silent Failures for Auto-Sync**: Don't annoy users with errors
   ```swift
   .autoSync(userUUID: user.id, silentFailure: true)
   ```

3. **Explicit Errors for User Actions**: Show errors for manual sync
   ```swift
   SyncButton(userUUID: user.id) // Shows alerts on error
   ```

4. **Check Before Syncing**: Use `shouldSync()` to avoid unnecessary calls
   ```swift
   if syncService.shouldSync(threshold: 300) {
       // Only sync if needed
   }
   ```

## 🔧 Error Handling

### Silent Error Handling (Auto-Sync)
```swift
do {
    try await syncService.syncSnapshot(userUUID: user.id, context: modelContext)
} catch {
    print("Auto-sync failed: \(error)") // Log only
}
```

### User-Facing Error Handling (Manual Sync)
```swift
do {
    try await syncService.syncSnapshot(userUUID: user.id, context: modelContext)
} catch let error as APIError {
    errorMessage = error.localizedDescription
    showError = true
} catch {
    errorMessage = "Sync failed. Please try again."
    showError = true
}
```

## 🎯 Best Practices

✅ **DO:**
- Use auto-sync with threshold for background updates
- Add pull-to-refresh for user-initiated sync
- Show sync status in settings/profile views
- Use silent failures for auto-sync
- Check `shouldSync()` before syncing

❌ **DON'T:**
- Sync on every view appear without threshold
- Show error alerts for auto-sync
- Sync without checking if needed
- Block UI during sync (use async/await)
- Sync during critical user operations

## 📱 Platform Considerations

### iOS/iPadOS
```swift
// Standard implementation works great
.autoSync(userUUID: user.id)
.syncRefreshable(userUUID: user.id)
```

### macOS
```swift
// Consider toolbar placement
.syncToolbar(userUUID: user.id, placement: .automatic)
```

### watchOS
```swift
// Minimize sync frequency, use larger thresholds
.autoSync(userUUID: user.id, threshold: 600) // 10 minutes
```

## 🧪 Testing

```swift
#Preview {
    MyView(currentUser: PreviewData.shared.user2)
        .modelContainer(PreviewData.shared.container)
}
```

## 🔍 Debugging

```swift
// Check sync state
print("Is syncing: \(syncService.isSyncing)")
print("Last sync: \(syncService.lastSyncDate?.description ?? "never")")
print("Should sync: \(syncService.shouldSync())")

// Watch for sync completion
if let lastSync = syncService.lastSyncDate {
    print("Last synced: \(lastSync.formatted(.relative(presentation: .numeric)))")
}
```
