# Current User Authentication Fix - Summary

## Problem
The app was using `@Query(sort: \User.name) private var users: [User]` and then accessing `users.first` to get the "current user". This caused a critical bug where:
1. When a friend with an alphabetically earlier name was added, they would become `users.first`
2. The app would incorrectly treat this friend as the current user
3. Additionally, `AddFriendSheet` was incorrectly calling `modelContext.insert(user)` when it should have been inserting the friend

## Solution
Implemented authentication-based user querying using the UUID stored in Keychain via `AuthService`.

### Changes Made

#### 1. Created `CurrentUserQuery.swift` (NEW FILE)
A property wrapper and helper utilities to query the authenticated user:
- `@CurrentUserQuery`: A property wrapper that automatically fetches the current user based on the UUID stored in AuthService
- `ModelContext.fetchCurrentUser()`: Extension method for non-view contexts
- `View.withCurrentUser()`: View modifier for providing current user to view hierarchy

**Usage:**
```swift
@CurrentUserQuery private var currentUser
```

This will automatically fetch the user whose UUID matches the one stored in the Keychain.

#### 2. Updated `ContentView.swift`
**Before:**
```swift
@Query(sort: \User.name) private var users: [User]
// ...
EventListView(currentUser: users.first)
```

**After:**
```swift
@CurrentUserQuery private var currentUser
// ...
EventListView(currentUser: currentUser)
```

Now the current user is based on authentication, not alphabetical order.

#### 3. Updated `CreateEventView.swift`
**Before:**
```swift
@Query(sort: \User.name) private var users: [User]
```

**After:**
```swift
@CurrentUserQuery private var currentUser

private var availableOrganizers: [User] {
    guard let currentUser else { return [] }
    return [currentUser] + currentUser.friends
}
```

Only shows the current user and their friends as potential organizers.

#### 4. Updated `EditEventView.swift`
Same changes as CreateEventView - now uses `@CurrentUserQuery` instead of querying all users.

#### 5. Fixed `AddFriendSheet.swift`
**Before:**
```swift
friend = User(...)
user.friends.append(friend)
modelContext.insert(user)  // ❌ Wrong! Re-inserting current user
```

**After:**
```swift
friend = User(...)
modelContext.insert(friend)  // ✅ Correct! Inserting the new friend
```

This was causing SwiftData confusion and potential data corruption.

## How It Works

1. When a user creates their profile via `CreateFirstUserView`, the `UserRepository.createUser()` method saves their UUID to the Keychain via `AuthService.saveAuthData()`

2. The `@CurrentUserQuery` property wrapper:
   - Reads the authenticated user's UUID from the Keychain
   - Creates a SwiftData query predicate that filters by that UUID
   - Returns the matching User object (or nil if not found)

3. All views now receive the correct current user based on authentication, not alphabetical sorting

## Benefits

✅ **Secure**: Current user is based on authenticated UUID, not arbitrary sorting
✅ **Bug-free**: Adding friends with any name won't affect current user identity  
✅ **Scalable**: Can easily support multi-user scenarios or user switching
✅ **Consistent**: Single source of truth for current user across the app
✅ **Type-safe**: Compile-time safety with property wrapper pattern

## Testing Recommendations

1. Create a user profile
2. Add a friend whose name comes alphabetically before yours (e.g., if you're "Bob", add "Alice")
3. Verify that you remain the current user and can access your own profile
4. Create events and verify organizer selection works correctly
5. Test friend list and event list to ensure data integrity

## Notes

- The `KeychainHelper.readString(forKey:)` is called synchronously in the property wrapper initializer because SwiftData's `@Query` requires the predicate to be set at initialization time
- The `AuthService` is already properly saving authentication data when users are created
- All other views that accept `currentUser: User?` as a parameter don't need changes
