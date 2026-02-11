# Snapshot Sync Architecture

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                          SwiftUI Views                          │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐            │
│  │ EventList   │  │ FriendList  │  │  Profile    │            │
│  │    View     │  │    View     │  │    View     │            │
│  └─────────────┘  └─────────────┘  └─────────────┘            │
│         │                │                 │                     │
│         └────────────────┴─────────────────┘                    │
│                          │                                       │
└──────────────────────────┼───────────────────────────────────────┘
                           │
                           │ Uses
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                      Sync Components                            │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐            │
│  │ SyncButton  │  │ SyncStatus  │  │    View     │            │
│  │             │  │    View     │  │  Modifiers  │            │
│  └─────────────┘  └─────────────┘  └─────────────┘            │
│         │                │                 │                     │
│         └────────────────┴─────────────────┘                    │
│                          │                                       │
│                          │ Observes                              │
│                          ▼                                       │
│              ┌───────────────────────┐                          │
│              │    SyncService        │                          │
│              │  @MainActor           │                          │
│              │  ObservableObject     │                          │
│              │                       │                          │
│              │  @Published           │                          │
│              │  - isSyncing          │                          │
│              │  - lastSyncDate       │                          │
│              │  - syncError          │                          │
│              └───────────────────────┘                          │
└──────────────────────────┼───────────────────────────────────────┘
                           │
                           │ Calls
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Repository Layer                             │
│              ┌───────────────────────┐                          │
│              │  UserRepository       │                          │
│              │  (Actor)              │                          │
│              │                       │                          │
│              │  - getSnapshot()      │                          │
│              │  - syncSnapshot       │                          │
│              │    ToSwiftData()      │                          │
│              └───────────────────────┘                          │
│                          │                                       │
└──────────────────────────┼───────────────────────────────────────┘
                           │
              ┌────────────┴────────────┐
              │                         │
              ▼                         ▼
┌─────────────────────────┐   ┌─────────────────────────┐
│      APIClient          │   │   SwiftData Context     │
│      (Actor)            │   │   (ModelContext)        │
│                         │   │                         │
│  - request<T>()         │   │  - insert()             │
│  - performRequest()     │   │  - fetch()              │
│  - validateResponse()   │   │  - save()               │
└─────────────────────────┘   └─────────────────────────┘
              │                         │
              │ Network Call            │ Persistence
              ▼                         ▼
┌─────────────────────────┐   ┌─────────────────────────┐
│   Server API            │   │  Local Database         │
│                         │   │  (SQLite)               │
│  GET /snapshot/<uuid>   │   │                         │
│                         │   │  Models:                │
│  Returns:               │   │  - User                 │
│  {                      │   │  - Event                │
│    profile: {...}       │   │  - EventResponse        │
│    friends: [...]       │   │                         │
│    organizedEvents:[.]  │   │  Relationships          │
│    participatingEvents  │   │  maintained             │
│  }                      │   │                         │
└─────────────────────────┘   └─────────────────────────┘
```

## Data Flow

### User-Initiated Sync

```
1. User Action (Button/Pull-to-Refresh)
   │
   ▼
2. SyncButton/View calls SyncService.syncSnapshot()
   │
   ▼
3. SyncService sets isSyncing = true
   │
   ▼
4. SyncService → UserRepository.getSnapshot()
   │
   ▼
5. UserRepository → APIClient.request()
   │
   ▼
6. APIClient → Network Request to /snapshot/<uuid>
   │
   ▼
7. Server → Returns SnapshotResponse JSON
   │
   ▼
8. Decode to SnapshotResponse model
   │
   ▼
9. UserRepository.syncSnapshotToSwiftData()
   │
   ├─▶ Sync Profile (User model)
   │
   ├─▶ Sync Friends ([User] models)
   │
   ├─▶ Sync Organized Events ([Event] models)
   │
   └─▶ Sync Participating Events ([Event] models)
   │
   ▼
10. ModelContext.save()
   │
   ▼
11. SwiftData updates @Query properties
   │
   ▼
12. SwiftUI automatically re-renders views
   │
   ▼
13. SyncService sets isSyncing = false, lastSyncDate = now
   │
   ▼
14. UI shows updated data & sync status
```

### Auto-Sync Flow

```
1. View appears with .autoSync() modifier
   │
   ▼
2. Check: syncService.shouldSync(threshold: 300)
   │
   ├─▶ Last sync < 5 min ago → Skip
   │
   └─▶ Last sync > 5 min ago → Continue
       │
       ▼
3. Follow same flow as User-Initiated Sync
   │
   ▼
4. On error: Log silently (don't show alert)
```

## Component Interactions

### SyncService
```swift
@MainActor
class SyncService: ObservableObject {
    // State
    @Published var isSyncing: Bool
    @Published var lastSyncDate: Date?
    @Published var syncError: Error?
    
    // Methods
    func syncSnapshot(userUUID:context:) async throws
    func shouldSync(threshold:) -> Bool
}
```

### UserRepository
```swift
actor UserRepository {
    // Network
    func getSnapshot(uuid:) async throws -> SnapshotResponse
    
    // Sync
    @MainActor
    func syncSnapshotToSwiftData(
        snapshot:
        currentUserUUID:
        context:
    ) throws
    
    // Helpers
    @MainActor
    func syncUserFromDTO(_:into:) -> User
    
    @MainActor
    func syncEventFromDTO(_:context:) -> Event
}
```

## Model Structure

```
User (SwiftData Model)
├─ id: UUID
├─ name: String
├─ age: Int
├─ gender: String
├─ bio: String
├─ interests: [String]
├─ photoData: Data?
├─ inviteCode: String?
├─ friends: [User] ─────────┐
├─ organizedEvents: [Event] ─┼───┐
└─ participatingEvents: [Event]   │
                                  │
Event (SwiftData Model)           │
├─ id: UUID                       │
├─ name: String                   │
├─ eventDate: Date                │
├─ location: String               │
├─ notes: String                  │
├─ organizers: [User] ←───────────┘
├─ participants: [User] ←─────────┘
└─ responses: [EventResponse]
                  │
EventResponse     │
├─ id: UUID       │
├─ status: RSVPStatus
├─ user: User? ←──┘
└─ event: Event?
```

## Thread Safety

```
┌──────────────────────────┐
│  Main Thread (@MainActor)│
│  ┌──────────────────┐    │
│  │  SyncService     │    │
│  │  ObservableObject│    │
│  └──────────────────┘    │
│          │               │
│          │ async/await   │
│          ▼               │
│  ┌──────────────────┐    │
│  │  SwiftData       │    │
│  │  ModelContext    │    │
│  └──────────────────┘    │
└──────────────────────────┘
           │
           │ async/await
           ▼
┌──────────────────────────┐
│  Background Thread       │
│  ┌──────────────────┐    │
│  │  UserRepository  │    │
│  │  (Actor)         │    │
│  └──────────────────┘    │
│          │               │
│          │ async/await   │
│          ▼               │
│  ┌──────────────────┐    │
│  │  APIClient       │    │
│  │  (Actor)         │    │
│  └──────────────────┘    │
└──────────────────────────┘
           │
           │ URLSession
           ▼
    Network Request
```

## Error Handling

```
Error Occurs
    │
    ├─▶ APIError.offline
    │   └─▶ Show: "You appear to be offline"
    │
    ├─▶ APIError.unauthorized
    │   └─▶ Show: "Session expired, please sign in"
    │
    ├─▶ APIError.serverError
    │   └─▶ Show: "Server error, try again later"
    │
    ├─▶ APIError.decodingError
    │   └─▶ Show: "Failed to process response"
    │
    └─▶ Other errors
        └─▶ Show: Generic error message

Auto-Sync Errors:
    └─▶ Log only, don't show alert

User-Initiated Sync Errors:
    └─▶ Show alert with error message
```

## Performance Optimizations

1. **Throttling**: shouldSync() prevents excessive API calls
2. **Actor Isolation**: Thread-safe repository operations
3. **Async/Await**: Non-blocking network operations
4. **Selective Updates**: Only update changed models
5. **Efficient Queries**: FetchDescriptor with predicates
6. **External Storage**: Photos stored separately (@Attribute(.externalStorage))

## Security Considerations

```
1. Authentication Flow
   ┌─────────────┐
   │ AuthService │
   └─────────────┘
         │
         ├─▶ Token stored in Keychain
         │
         └─▶ Token included in all API requests
             (Bearer Authorization header)

2. Data Protection
   └─▶ Local data encrypted by iOS
   └─▶ Network requests use HTTPS
   └─▶ UUIDs prevent enumeration attacks

3. Authorization
   └─▶ Server validates token
   └─▶ User can only access own snapshot
```
