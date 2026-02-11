# API Models Update - Snapshot Response Compatibility

## Problem Identified

The original `EventDTO` model was not compatible with the actual server response. The server returns full user objects and response objects, not just UUIDs.

## Server Response Structure

```json
{
  "profile": { UserDTO },
  "friends": [ UserDTO, ... ],
  "organizedEvents": [
    {
      "uuid": "...",
      "name": "...",
      "eventDate": "2026-02-10T21:32:00",
      "location": "...",
      "notes": "...",
      "organizers": [ UserDTO, ... ],        // Full user objects
      "participants": [ UserDTO, ... ],      // Full user objects
      "responses": [                         // RSVP responses
        {
          "uuid": "...",
          "userUuid": "...",
          "eventUuid": "...",
          "status": "Pending"
        },
        ...
      ]
    }
  ],
  "participatingEvents": [
    {
      // Same as organizedEvents, plus:
      "myRsvpStatus": "Accepted"  // Current user's RSVP status
    }
  ]
}
```

## Changes Made

### 1. Updated EventDTO (APIModels.swift)

**Before:**
```swift
struct EventDTO: Codable {
    let uuid: UUID
    let name: String
    let eventDate: Date
    let location: String
    let notes: String
    let organizers: [UUID]              // ❌ Wrong - was just UUIDs
    let participants: [ParticipantDTO]  // ❌ Wrong - was custom DTO
}
```

**After:**
```swift
struct EventDTO: Codable {
    let uuid: UUID
    let name: String
    let eventDate: Date
    let location: String
    let notes: String
    let organizers: [UserDTO]           // ✅ Full user objects
    let participants: [UserDTO]         // ✅ Full user objects
    let responses: [EventResponseDTO]   // ✅ Added RSVP responses
    let myRsvpStatus: String?           // ✅ Current user's status (optional)
}
```

### 2. Added EventResponseDTO

```swift
struct EventResponseDTO: Codable {
    let uuid: UUID
    let userUuid: UUID
    let eventUuid: UUID
    let status: String  // "Pending", "Accepted", "Declined"
}
```

### 3. Updated UserRepository Sync Logic

**Enhanced `syncEventFromDTO` to:**
- Sync all organizer users (create or update)
- Sync all participant users (create or update)
- Create/update the event with proper relationships
- Sync RSVP responses for all participants

**Added `syncEventResponses` to:**
- Find or create EventResponse records
- Link responses to users and events
- Update RSVP statuses

### 4. Updated EventRepository

Updated the `syncEventFromDTO` method to handle the new structure with full user objects instead of UUIDs.

## Why This Structure?

The server sends full user objects instead of just UUIDs because:
1. **Efficiency**: One API call gets all the data needed
2. **Consistency**: All user data is synchronized together
3. **Completeness**: Includes user details for event participants without additional API calls

## Request vs Response DTOs

**Important distinction:**

- **Creating/Updating Events** (Requests): Still use `[UUID]` for organizers
  ```swift
  struct CreateEventRequest: Codable {
      let organizers: [UUID]  // ✅ Still correct
  }
  ```

- **Reading Events** (Responses): Use full `[UserDTO]` objects
  ```swift
  struct EventDTO: Codable {
      let organizers: [UserDTO]  // ✅ Now correct
  }
  ```

This is a common pattern in REST APIs - you send minimal data (UUIDs) when creating, but receive full objects when reading.

## Compatibility

✅ **Now compatible with server response**
- Parses full user objects in organizers/participants
- Handles RSVP responses array
- Supports myRsvpStatus for participating events
- Maintains backward compatibility with create/update operations

## Testing the Changes

You can test the sync with this sample response:

```swift
let jsonString = """
{
  "profile": { "uuid": "...", "name": "...", ... },
  "friends": [...],
  "organizedEvents": [...],
  "participatingEvents": [...]
}
"""

let data = jsonString.data(using: .utf8)!
let decoder = JSONDecoder()
decoder.dateDecodingStrategy = .iso8601
let snapshot = try decoder.decode(SnapshotResponse.self, from: data)
```

## Migration Notes

If you have existing code that uses EventDTO:
- Code that **reads** event data: No changes needed (will automatically get more data)
- Code that **creates** events: No changes needed (still uses CreateEventRequest with UUIDs)
- Code that **syncs** events: Updated to handle new structure automatically
