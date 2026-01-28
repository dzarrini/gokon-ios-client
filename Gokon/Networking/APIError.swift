import Foundation

enum APIError: LocalizedError {
    case unauthorized
    case notFound
    case badRequest(String?)
    case serverError(Int)
    case networkError(Error)
    case decodingError(Error)
    case encodingError(Error)
    case invalidURL
    case invalidResponse
    case offline
    case unknown(String?)

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "Your session has expired. Please sign in again."
        case .notFound:
            return "The requested resource was not found."
        case .badRequest(let message):
            return message ?? "Invalid request. Please try again."
        case .serverError(let code):
            return "Server error (\(code)). Please try again later."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .decodingError:
            return "Failed to process server response."
        case .encodingError:
            return "Failed to prepare request data."
        case .invalidURL:
            return "Invalid URL."
        case .invalidResponse:
            return "Invalid server response."
        case .offline:
            return "You appear to be offline. Please check your connection."
        case .unknown(let message):
            return message ?? "An unknown error occurred."
        }
    }

    var isRetryable: Bool {
        switch self {
        case .serverError, .networkError, .offline:
            return true
        default:
            return false
        }
    }

    var shouldClearAuth: Bool {
        switch self {
        case .unauthorized:
            return true
        default:
            return false
        }
    }
}
