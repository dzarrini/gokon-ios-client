# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Gokon is a multi-platform SwiftUI application targeting iOS, macOS, and visionOS. The project uses Xcode 26.2 and Swift 5.0 with modern Swift concurrency features enabled.

## Build and Development Commands

### Building the Project
```bash
# Build for all platforms
xcodebuild -project Gokon.xcodeproj -scheme Gokon -configuration Debug

# Build for specific platform (iOS)
xcodebuild -project Gokon.xcodeproj -scheme Gokon -sdk iphoneos -configuration Debug

# Build for macOS
xcodebuild -project Gokon.xcodeproj -scheme Gokon -sdk macosx -configuration Debug

# Build for visionOS
xcodebuild -project Gokon.xcodeproj -scheme Gokon -sdk xros -configuration Debug
```

### Running in Simulator
```bash
# Open in Xcode (recommended for running)
open Gokon.xcodeproj

# Build and run iOS simulator from command line
xcodebuild -project Gokon.xcodeproj -scheme Gokon -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 16 Pro' clean build
```

### Cleaning Build Artifacts
```bash
xcodebuild -project Gokon.xcodeproj -scheme Gokon clean
```

## Project Structure

- **Gokon/** - Main source directory containing Swift files
  - `GokonApp.swift` - App entry point with @main attribute
  - `ContentView.swift` - Root SwiftUI view
  - `Assets.xcassets/` - Asset catalog for images, colors, and app icons

- **Gokon.xcodeproj/** - Xcode project configuration
  - Uses PBXFileSystemSynchronizedRootGroup for automatic file discovery

## Technical Details

### Platform Support
- **iOS**: Deployment target 26.2
- **macOS**: Deployment target 26.2
- **visionOS**: Deployment target 26.2
- Supports iPhone, iPad, and Apple Vision Pro (device families 1, 2, 7)

### Swift Configuration
- Swift 5.0 with approachable concurrency enabled
- MainActor isolation by default (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`)
- Upcoming feature flags enabled for member import visibility
- SwiftUI Previews enabled

### App Capabilities
- App Sandbox enabled
- User-selected files access (readonly)
- App Groups registration enabled
- Info.plist generated automatically
