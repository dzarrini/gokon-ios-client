import Foundation

enum HTTPMethod: String {
    case GET
    case POST
    case PUT
    case DELETE
}

enum APIEndpoint {
    // User
    case createUser
    case getProfile(uuid: UUID)
    case updateProfile(uuid: UUID)
    case getSnapshot(uuid: UUID)
    case uploadPhoto(uuid: UUID)

    // Friends
    case addFriend(uuid: UUID)
    case removeFriend(uuid: UUID)

    // Events
    case createEvent(userUUID: UUID)
    case getEvent(eventUUID: UUID)
    case updateEvent(eventUUID: UUID)
    case deleteEvent(eventUUID: UUID)

    // Participants
    case addParticipant(eventUUID: UUID)
    case removeParticipant(eventUUID: UUID, participantUUID: UUID)

    // RSVP
    case updateRSVP(eventUUID: UUID)

    #if DEBUG
    private static let baseURL = "http://localhost:8080"
    #else
    private static let baseURL = "https://gokon.com"
    #endif

    var path: String {
        switch self {
        case .createUser:
            return "/create"
        case .getProfile(let uuid):
            return "/profile/\(uuid.uuidString)"
        case .updateProfile(let uuid):
            return "/profile/\(uuid.uuidString)"
        case .getSnapshot(let uuid):
            return "/snapshot/\(uuid.uuidString)"
        case .uploadPhoto(let uuid):
            return "/profile/\(uuid.uuidString)/photo"
        case .addFriend(let uuid):
            return "/friend/\(uuid.uuidString)"
        case .removeFriend(let uuid):
            return "/friend/remove/\(uuid.uuidString)"
        case .createEvent(let userUUID):
            return "/event/\(userUUID.uuidString)"
        case .getEvent(let eventUUID):
            return "/event/\(eventUUID.uuidString)"
        case .updateEvent(let eventUUID):
            return "/event/\(eventUUID.uuidString)"
        case .deleteEvent(let eventUUID):
            return "/event/\(eventUUID.uuidString)"
        case .addParticipant(let eventUUID):
            return "/event/\(eventUUID.uuidString)/participant"
        case .removeParticipant(let eventUUID, let participantUUID):
            return "/event/\(eventUUID.uuidString)/participant/\(participantUUID.uuidString)"
        case .updateRSVP(let eventUUID):
            return "/rsvp/\(eventUUID.uuidString)"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .createUser, .addFriend, .createEvent, .addParticipant, .uploadPhoto:
            return .POST
        case .getProfile, .getSnapshot, .getEvent:
            return .GET
        case .updateProfile, .updateEvent, .updateRSVP:
            return .PUT
        case .removeFriend, .deleteEvent, .removeParticipant:
            return .DELETE
        }
    }

    var url: URL? {
        URL(string: Self.baseURL + path)
    }

    var requiresAuth: Bool {
        switch self {
        case .createUser:
            return false
        default:
            return true
        }
    }

    var contentType: String {
        switch self {
        case .uploadPhoto:
            return "multipart/form-data"
        default:
            return "application/json"
        }
    }
}
