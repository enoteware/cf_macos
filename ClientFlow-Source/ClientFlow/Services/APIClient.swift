//
//  APIClient.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// HTTP client for the Agent API
class APIClient {
    // MARK: - Properties

    private let baseURL = URL(string: "https://app.noteware.dev/api/agent")!
    private let session: URLSession
    private let authManager: AuthManager

    // MARK: - Initialization

    init(authManager: AuthManager = .shared) {
        self.authManager = authManager

        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 300
        configuration.waitsForConnectivity = true

        self.session = URLSession(configuration: configuration)
    }

    // MARK: - Public Methods

    /// Generic request method for all API calls
    func request<T: Decodable>(
        endpoint: String,
        method: HTTPMethod = .get,
        queryItems: [URLQueryItem]? = nil,
        body: Encodable? = nil,
        idempotencyKey: String? = nil
    ) async throws -> T {
        guard let authHeaders = try await authManager.getAuthHeaders() else {
            throw APIError.unauthorized
        }

        let url = buildURL(endpoint: endpoint, queryItems: queryItems)
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue

        // Add required headers
        for (key, value) in authHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }

        // Add request ID
        let requestId = UUID().uuidString
        request.setValue(requestId, forHTTPHeaderField: "x-request-id")

        // Add idempotency key for mutations
        if let idempotencyKey = idempotencyKey {
            request.setValue(idempotencyKey, forHTTPHeaderField: "x-idempotency-key")
        }

        // Add content type for requests with body
        if body != nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        // Encode body if present
        if let body = body {
            request.httpBody = try JSONEncoder().encode(body)
        }

        // Perform request
        let (data, response) = try await session.data(for: request)

        // Check response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200...299:
            // Success - decode response
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(T.self, from: data)

        case 400:
            // Bad request - try to parse error
            if let errorResponse = try? JSONDecoder().decode(APIErrorResponse.self, from: data) {
                throw APIError.badRequest(errorResponse.error)
            }
            throw APIError.badRequest("Bad request")

        case 401:
            throw APIError.unauthorized

        case 403:
            throw APIError.forbidden

        case 404:
            throw APIError.notFound

        case 429:
            throw APIError.rateLimited

        case 500...599:
            throw APIError.serverError

        default:
            throw APIError.unknown(httpResponse.statusCode)
        }
    }

    /// Request method for endpoints that don't return data (e.g., DELETE)
    func request(
        endpoint: String,
        method: HTTPMethod,
        queryItems: [URLQueryItem]? = nil,
        body: Encodable? = nil,
        idempotencyKey: String? = nil
    ) async throws {
        let _: EmptyResponse = try await request(
            endpoint: endpoint,
            method: method,
            queryItems: queryItems,
            body: body,
            idempotencyKey: idempotencyKey
        )
    }

    // MARK: - Private Methods

    private func buildURL(endpoint: String, queryItems: [URLQueryItem]?) -> URL {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: true)!
        components.path = endpoint

        if let queryItems = queryItems, !queryItems.isEmpty {
            components.queryItems = queryItems
        }

        return components.url!
    }
}

// MARK: - Supporting Types

/// HTTP methods
enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case patch = "PATCH"
    case delete = "DELETE"
}

/// Empty response for endpoints that return no data
struct EmptyResponse: Decodable {}

/// API error response structure
struct APIErrorResponse: Decodable {
    let error: String
}

/// API errors
enum APIError: LocalizedError {
    case unauthorized
    case forbidden
    case notFound
    case badRequest(String)
    case rateLimited
    case serverError
    case invalidResponse
    case networkError(Error)
    case decodingError(Error)
    case unknown(Int)

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "Authentication required. Please check your API key and user ID in settings."
        case .forbidden:
            return "Access forbidden. You don't have permission to perform this action."
        case .notFound:
            return "Resource not found."
        case .badRequest(let message):
            return "Bad request: \(message)"
        case .rateLimited:
            return "Rate limit exceeded. Please try again later."
        case .serverError:
            return "Server error. Please try again later."
        case .invalidResponse:
            return "Invalid response from server."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .decodingError(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        case .unknown(let code):
            return "Unknown error (HTTP \(code))"
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .unauthorized:
            return "Go to Settings and verify your API key and user ID are correct."
        case .rateLimited:
            return "Wait a moment before trying again."
        case .networkError:
            return "Check your internet connection and try again."
        default:
            return "Try again, or contact support if the problem persists."
        }
    }
}