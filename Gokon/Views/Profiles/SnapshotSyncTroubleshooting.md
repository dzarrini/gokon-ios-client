# Snapshot Sync - Troubleshooting Guide

## Common Issues and Solutions

### 1. Sync Not Triggering

#### Problem
Auto-sync doesn't work when view appears.

#### Possible Causes
- Last sync was within the threshold period
- User UUID is nil
- ModelContext not available

#### Solutions
```swift
// Check if sync is needed
if syncService.shouldSync(threshold: 300) {
    print("Sync needed")
} else {
    print("Sync not needed, last sync was recent")
}

// Verify user UUID
guard let userUUID = currentUser?.id else {
    print("Error: No user UUID available")
    return
}

// Verify ModelContext
@Environment(\.modelContext) private var modelContext
```

#### Debug
```swift
.task {
    print("Auto-sync triggered")
    print("Should sync: \(syncService.shouldSync())")
    print("Last sync: \(syncService.lastSyncDate?.description ?? "never")")
    print("Is syncing: \(syncService.isSyncing)")
    
    if syncService.shouldSync() {
        try? await syncService.syncSnapshot(
            userUUID: currentUser.id,
            context: modelContext
        )
    }
}
```

---

### 2. Data Not Updating After Sync

#### Problem
Sync completes successfully but UI doesn't update.

#### Possible Causes
- Not using @Query in the view
- ModelContext not saved
- Wrong context being used

#### Solutions
```swift
// ✅ Use @Query for reactive updates
@Query(sort: \User.name) private var users: [User]

// ❌ Don't store data in @State
@State private var users: [User] = [] // Wrong!

// ✅ Ensure context is saved
try context.save()

// ✅ Use the same ModelContext
@Environment(\.modelContext) private var modelContext
```

---

### 3. Duplicate Data After Sync

#### Problem
Users or events are duplicated after sync.

#### Possible Causes
- Sync logic not checking for existing models
- Different UUIDs for same entity

#### Solutions
```swift
// ✅ Correct: Check for existing before creating
let descriptor = FetchDescriptor<User>(
    predicate: #Predicate { $0.id == dto.uuid }
)

if let existingUser = try? context.fetch(descriptor).first {
    // Update existing
    existingUser.name = dto.name
    return existingUser
} else {
    // Create new
    let user = User(...)
    context.insert(user)
    return user
}
```

---

### 4. Sync Stuck in Loading State

#### Problem
`isSyncing` stays true indefinitely.

#### Possible Causes
- Network timeout without error
- Missing error handling
- Task not completing

#### Solutions
```swift
func syncSnapshot(userUUID: UUID, context: ModelContext) async throws {
    isSyncing = true
    
    // ✅ Use defer to always reset state
    defer {
        isSyncing = false
    }
    
    do {
        let snapshot = try await userRepository.getSnapshot(uuid: userUUID)
        try await userRepository.syncSnapshotToSwiftData(
            snapshot: snapshot,
            currentUserUUID: userUUID,
            context: context
        )
        lastSyncDate = Date()
    } catch {
        syncError = error
        throw error
    }
}
```

---

### 5. Authorization Errors

#### Problem
Getting 401 Unauthorized errors during sync.

#### Possible Causes
- Token expired
- Token not stored correctly
- Not sending token in request

#### Solutions
```swift
// Check if token exists
if let token = await AuthService.shared.authToken {
    print("Token: \(token)")
} else {
    print("No token available")
}

// Ensure token is sent
if endpoint.requiresAuth {
    if let token = await AuthService.shared.authToken {
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    } else {
        throw APIError.unauthorized
    }
}

// Handle unauthorized error
catch let error as APIError {
    if error.shouldClearAuth {
        // Clear auth and show login
        await AuthService.shared.clearAuth()
    }
}
```

---

### 6. Network Timeout

#### Problem
Sync fails with network timeout errors.

#### Possible Causes
- Slow network connection
- Large payload
- Server not responding

#### Solutions
```swift
// Increase timeout in APIClient
private init() {
    let config = URLSessionConfiguration.default
    config.timeoutIntervalForRequest = 60 // Increase from 30
    config.timeoutIntervalForResource = 120 // Increase from 60
    self.session = URLSession(configuration: config)
}

// Handle timeout errors
catch let error as URLError {
    if error.code == .timedOut {
        // Show retry option
        print("Request timed out, please try again")
    }
}
```

---

### 7. Relationship Issues

#### Problem
Relationships (friends, events) not syncing correctly.

#### Possible Causes
- Setting relationships before models are saved
- Not fetching existing related models
- Incorrect relationship configuration

#### Solutions
```swift
// ✅ Sync in correct order
// 1. Sync all users first
let currentUser = syncUserFromDTO(snapshot.profile, into: context)
let friends = snapshot.friends.map { syncUserFromDTO($0, into: context) }

// 2. Then set relationships
currentUser.friends = friends

// 3. Sync events
let events = snapshot.organizedEvents.map { syncEventFromDTO($0, context: context) }

// 4. Set event relationships
currentUser.organizedEvents = events

// 5. Save context
try context.save()
```

---

### 8. Memory Issues

#### Problem
App using too much memory during sync.

#### Possible Causes
- Loading all photos at once
- Too many models in memory
- Not releasing resources

#### Solutions
```swift
// Use @Attribute(.externalStorage) for photos
@Attribute(.externalStorage)
var photoData: Data?

// Batch processing for large datasets
let batchSize = 50
for batch in friends.chunked(into: batchSize) {
    autoreleasepool {
        for friendDTO in batch {
            _ = syncUserFromDTO(friendDTO, into: context)
        }
        try? context.save()
    }
}

// Extension for chunking
extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
```

---

### 9. Decoding Errors

#### Problem
Getting "Failed to process server response" errors.

#### Possible Causes
- Server response format changed
- Missing or extra fields
- Date format mismatch

#### Solutions
```swift
// Debug the raw response
func request<T: Decodable>(endpoint: APIEndpoint, body: (any Encodable)? = nil) async throws -> T {
    let data = try await performRequest(endpoint: endpoint, body: body)
    
    #if DEBUG
    // Print raw JSON response
    if let json = String(data: data, encoding: .utf8) {
        print("Response JSON: \(json)")
    }
    #endif
    
    do {
        return try decoder.decode(T.self, from: data)
    } catch {
        print("Decoding error: \(error)")
        throw APIError.decodingError(error)
    }
}

// Make optional fields optional in DTO
struct UserDTO: Codable {
    let uuid: UUID
    let name: String
    let age: Int
    let gender: String
    let bio: String
    let interests: [String]
    let inviteCode: String
    let photoURL: String? // Optional
}

// Use proper date decoding strategy
decoder.dateDecodingStrategy = .iso8601
```

---

### 10. Pull-to-Refresh Not Working

#### Problem
Pull-to-refresh doesn't trigger sync.

#### Possible Causes
- Wrong view hierarchy
- Missing async/await
- Not returning from closure

#### Solutions
```swift
// ✅ Correct implementation
List {
    // Content
}
.refreshable {
    // Must be async
    try? await SyncService.shared.syncSnapshot(
        userUUID: currentUser.id,
        context: modelContext
    )
}

// ❌ Wrong - not async
.refreshable {
    Task {
        try? await SyncService.shared.syncSnapshot(...)
    }
    // Missing await - refresh indicator won't wait
}

// ✅ Alternative with explicit await
.refreshable {
    await performSync()
}

func performSync() async {
    do {
        try await SyncService.shared.syncSnapshot(
            userUUID: currentUser.id,
            context: modelContext
        )
    } catch {
        print("Sync failed: \(error)")
    }
}
```

---

## Debugging Tools

### 1. Enable Verbose Logging

```swift
extension SyncService {
    func syncSnapshotWithLogging(userUUID: UUID, context: ModelContext) async throws {
        print("🔄 Starting sync for user: \(userUUID)")
        isSyncing = true
        
        defer {
            isSyncing = false
            print("✅ Sync completed")
        }
        
        do {
            print("📡 Fetching snapshot from server...")
            let snapshot = try await userRepository.getSnapshot(uuid: userUUID)
            print("📦 Received snapshot: \(snapshot.friends.count) friends, \(snapshot.organizedEvents.count) organized events")
            
            print("💾 Syncing to SwiftData...")
            try await userRepository.syncSnapshotToSwiftData(
                snapshot: snapshot,
                currentUserUUID: userUUID,
                context: context
            )
            
            lastSyncDate = Date()
            print("✅ Sync successful at \(lastSyncDate!)")
        } catch {
            print("❌ Sync failed: \(error)")
            syncError = error
            throw error
        }
    }
}
```

### 2. Inspect Sync State

```swift
struct SyncDebugView: View {
    @StateObject private var syncService = SyncService.shared
    
    var body: some View {
        Form {
            Section("Sync State") {
                LabeledContent("Is Syncing", value: "\(syncService.isSyncing)")
                
                if let lastSync = syncService.lastSyncDate {
                    LabeledContent("Last Sync", value: lastSync.formatted())
                } else {
                    LabeledContent("Last Sync", value: "Never")
                }
                
                if let error = syncService.syncError {
                    LabeledContent("Error", value: error.localizedDescription)
                }
                
                LabeledContent("Should Sync", value: "\(syncService.shouldSync())")
            }
        }
    }
}
```

### 3. Network Request Logging

```swift
// In APIClient
private func performRequest(endpoint: APIEndpoint, body: (any Encodable)? = nil) async throws -> Data {
    guard let url = endpoint.url else {
        throw APIError.invalidURL
    }
    
    #if DEBUG
    print("🌐 \(endpoint.method.rawValue) \(url)")
    if let body = body {
        let jsonData = try encoder.encode(body)
        if let jsonString = String(data: jsonData, encoding: .utf8) {
            print("📤 Request body: \(jsonString)")
        }
    }
    #endif
    
    let data = try await session.data(for: request).0
    
    #if DEBUG
    if let jsonString = String(data: data, encoding: .utf8) {
        print("📥 Response: \(jsonString)")
    }
    #endif
    
    return data
}
```

---

## Testing Tips

### 1. Test Sync in Isolation

```swift
@Test("Sync fetches and processes snapshot")
func testSnapshotSync() async throws {
    let userRepository = UserRepository()
    let testUUID = UUID()
    
    // Fetch snapshot
    let snapshot = try await userRepository.getSnapshot(uuid: testUUID)
    
    // Verify structure
    #expect(snapshot.profile.uuid == testUUID)
    #expect(!snapshot.friends.isEmpty)
}
```

### 2. Test Error Handling

```swift
@Test("Sync handles network errors")
func testSyncNetworkError() async {
    let syncService = SyncService.shared
    let badUUID = UUID()
    
    do {
        try await syncService.syncSnapshot(
            userUUID: badUUID,
            context: modelContext
        )
        Issue.record("Should have thrown error")
    } catch {
        // Expected
        #expect(error is APIError)
    }
}
```

### 3. Test Sync Throttling

```swift
@Test("Sync respects threshold")
func testSyncThreshold() async throws {
    let syncService = SyncService.shared
    
    // Perform first sync
    try await syncService.syncSnapshot(
        userUUID: testUUID,
        context: modelContext
    )
    
    // Should not sync again immediately
    #expect(!syncService.shouldSync(threshold: 300))
    
    // Should sync after threshold
    syncService.lastSyncDate = Date().addingTimeInterval(-400)
    #expect(syncService.shouldSync(threshold: 300))
}
```

---

## Performance Monitoring

```swift
func syncSnapshotWithTiming(userUUID: UUID, context: ModelContext) async throws {
    let startTime = Date()
    
    defer {
        let duration = Date().timeIntervalSince(startTime)
        print("⏱️ Sync took \(String(format: "%.2f", duration)) seconds")
    }
    
    try await syncSnapshot(userUUID: userUUID, context: context)
}
```

---

## Getting Help

If you're still experiencing issues:

1. **Check logs**: Enable verbose logging and review output
2. **Verify API**: Test endpoint with curl or Postman
3. **Check models**: Ensure DTOs match server response
4. **Test network**: Verify internet connection
5. **Review docs**: Re-read implementation guide
6. **Isolate problem**: Create minimal reproduction case

### Example curl test:
```bash
curl -X GET \
  "http://jarvis.local/snapshot/<UUID>" \
  -H "Authorization: Bearer <TOKEN>" \
  -H "Accept: application/json"
```

### Expected response:
```json
{
  "profile": { "uuid": "...", "name": "...", ... },
  "friends": [ { "uuid": "...", "name": "...", ... } ],
  "organizedEvents": [ { "uuid": "...", "name": "...", ... } ],
  "participatingEvents": [ { "uuid": "...", "name": "...", ... } ]
}
```
