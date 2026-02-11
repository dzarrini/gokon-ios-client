# Gokon

A social event coordination app built with SwiftUI for iOS, macOS, and visionOS. Create events, invite friends, and manage RSVPs all in one place.

## Features

- **User Profiles** — Create a profile with photo, bio, interests, and a unique invite code for friends to add you
- **Friend Management** — Add and remove friends using invite codes
- **Event Management** — Create events with date, location, notes, and multiple organizers; filter by upcoming or past
- **RSVP System** — Accept, decline, or leave responses pending with visual status indicators
- **Data Sync** — Snapshot-based sync pulls your full state (profile, friends, events, RSVPs) from the server

## Requirements

- Xcode 26.2+
- iOS 26.2+ / macOS 26.2+ / visionOS 26.2+
- Swift 5.0

## Getting Started

```bash
# Clone the repo
git clone https://github.com/your-username/Gokon.git

# Open in Xcode
open Gokon.xcodeproj
```

Build and run from Xcode targeting your preferred simulator or device.

### Command Line Build

```bash
# iOS
xcodebuild -project Gokon.xcodeproj -scheme Gokon -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' build

# macOS
xcodebuild -project Gokon.xcodeproj -scheme Gokon -sdk macosx build

# visionOS
xcodebuild -project Gokon.xcodeproj -scheme Gokon -sdk xros build
```

## Architecture

The app follows a repository pattern with Swift actors for thread safety:

```
Gokon/
├── Models/            # SwiftData models (User, Event, EventResponse)
├── Views/
│   ├── Profiles/      # Profile, friends, and sync views
│   ├── Events/        # Event list, detail, create/edit views
│   └── Shared/        # Reusable UI components
├── Repositories/      # API + SwiftData sync (UserRepository, EventRepository)
├── Networking/        # APIClient, endpoints, DTOs, error types
├── Services/          # Auth, Keychain, network monitoring
└── Utilities/         # Constants and extensions
```

**Key patterns:**

- **SwiftData** for local persistence with model relationships
- **Swift Actors** (`APIClient`, `AuthService`, repositories) for concurrency safety
- **Repository Pattern** bridging REST API calls and local SwiftData sto


rage
- **Bearer Token Auth** with Keychain-backed storage

## Backend

The app communicates with a REST API. Key endpoint groups:

| Area         | Examples                                      |
|--------------|-----------------------------------------------|
| Users        | Create, get/update profile, upload photo, snapshot sync |
| Friends      | Add by invite code, remove                    |
| Events       | CRUD operations, add/remove participants      |
| RSVP         | Update response status per event              |

## Demo

This is a demo with [gokon-server](https://github.com/dzarrini/gokon-server) running on a local network. 

https://github.com/user-attachments/assets/dcc5c1c8-7964-4adb-b69f-9e69381f19d9

## License

All rights reserved.
