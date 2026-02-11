import SwiftUI
import SwiftData

/// A property wrapper that queries the authenticated current user from SwiftData
@propertyWrapper
struct CurrentUserQuery: DynamicProperty {
    @Query private var users: [User]
    
    init() {
        let userUUID = Task {
            await AuthService.shared.userUUID
        }
        
        // We need to get the UUID synchronously for the query predicate
        // Using a workaround to access keychain synchronously
        if let uuid = try? KeychainHelper.readString(forKey: "user_uuid"),
           let userUUID = UUID(uuidString: uuid) {
            let predicate = #Predicate<User> { user in
                user.id == userUUID
            }
            _users = Query(filter: predicate)
        } else {
            // No authenticated user
            _users = Query(filter: #Predicate<User> { _ in false })
        }
    }
    
    var wrappedValue: User? {
        users.first
    }
    
    var projectedValue: Binding<User?> {
        Binding(
            get: { wrappedValue },
            set: { _ in }
        )
    }
}

/// Extension to help fetch current user in non-view contexts
extension ModelContext {
    /// Fetches the currently authenticated user from SwiftData
    func fetchCurrentUser() throws -> User? {
        guard let uuidString = try? KeychainHelper.readString(forKey: "user_uuid"),
              let userUUID = UUID(uuidString: uuidString) else {
            return nil
        }
        
        let descriptor = FetchDescriptor<User>(
            predicate: #Predicate { $0.id == userUUID }
        )
        
        return try fetch(descriptor).first
    }
}

/// A view modifier that provides the current authenticated user to the view hierarchy
struct WithCurrentUser<Content: View>: View {
    @CurrentUserQuery private var currentUser
    let content: (User?) -> Content
    
    var body: some View {
        content(currentUser)
    }
}

extension View {
    /// Provides the current authenticated user to the closure
    func withCurrentUser<Content: View>(@ViewBuilder content: @escaping (User?) -> Content) -> some View {
        WithCurrentUser(content: content)
    }
}
