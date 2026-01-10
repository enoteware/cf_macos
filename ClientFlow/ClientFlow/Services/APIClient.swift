//
//  APIClient.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation
#if DEBUG
import Darwin
#endif

/// HTTP client for the Agent API
class APIClient {
    // MARK: - Properties

    private let baseURL = URL(string: "https://app.noteware.dev/api/agent")!
    private let session: URLSession
    private let authManager: AuthManager
    private let logger = Logger.shared

    // MARK: - Initialization

    init(authManager: AuthManager = .shared) {
        self.authManager = authManager

        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 10  // Reduced from 30 to fail faster
        configuration.timeoutIntervalForResource = 30  // Reduced from 300
        configuration.waitsForConnectivity = false  // Don't wait for connectivity, fail fast
        configuration.allowsCellularAccess = true
        configuration.httpShouldUsePipelining = false

        self.session = URLSession(configuration: configuration)
        
        #if DEBUG
        // Diagnostic: Test DNS resolution
        Self.testDNSResolution(host: "app.noteware.dev")
        
        // Run full diagnostics on first launch
        _Concurrency.Task {
            let diagnostics = NetworkDiagnostics()
            await diagnostics.runFullDiagnostics(host: "app.noteware.dev")
        }
        #endif
    }
    
    #if DEBUG
    /// Test DNS resolution for diagnostic purposes
    private static func testDNSResolution(host: String) {
        let logger = Logger.shared
        let hostRef = CFHostCreateWithName(nil, host as CFString).takeRetainedValue()
        var success: DarwinBoolean = false
        CFHostStartInfoResolution(hostRef, .addresses, nil)
        
        if let addresses = CFHostGetAddressing(hostRef, &success)?.takeUnretainedValue() as? [Data] {
            logger.info("✅ DNS Resolution: \(host) resolved to \(addresses.count) address(es)", category: "APIClient")
            for (index, address) in addresses.enumerated().prefix(3) {
                var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                let result = address.withUnsafeBytes { bytes -> Int32 in
                    guard let sockaddr = bytes.bindMemory(to: sockaddr.self).baseAddress else {
                        return -1
                    }
                    return getnameinfo(sockaddr, socklen_t(address.count), &hostname, socklen_t(hostname.count), nil, 0, NI_NUMERICHOST)
                }
                if result == 0, let ip = String(validatingUTF8: hostname) {
                    logger.info("  Address \(index + 1): \(ip)", category: "APIClient")
                }
            }
        } else {
            logger.error("❌ DNS Resolution: FAILED for \(host)", category: "APIClient")
            logger.warning("  This indicates a network/DNS issue, not necessarily sandbox", category: "APIClient")
        }
    }
    #endif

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
            logger.error("No auth headers available - API key missing", category: "APIClient")
            throw APIError.unauthorized
        }
        
        logger.info("Making \(method.rawValue) request to: \(endpoint)", category: "APIClient")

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

        // Perform request with timeout handling
        logger.debug("Starting network request...", category: "APIClient")
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
            logger.debug("Network request completed", category: "APIClient")
        } catch {
            logger.error("Network request failed: \(error.localizedDescription)", category: "APIClient")
            if let urlError = error as? URLError {
                logger.error("URLError code: \(urlError.code.rawValue) (\(urlError.code))", category: "APIClient")
                logger.error("URLError description: \(urlError.localizedDescription)", category: "APIClient")
                let nsError = error as NSError
                if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? NSError {
                    logger.error("Underlying error: \(underlying.domain) (\(underlying.code)) - \(underlying.localizedDescription)", category: "APIClient")
                }
                
                switch urlError.code {
                case .cannotFindHost:
                    logger.error("❌ Cannot find host - DNS resolution failed", category: "APIClient")
                    logger.info("  Possible causes:", category: "APIClient")
                    logger.info("    - DNS server unreachable", category: "APIClient")
                    logger.info("    - App Sandbox blocking network access", category: "APIClient")
                    logger.info("    - Firewall/VPN blocking", category: "APIClient")
                    logger.info("    - Invalid hostname", category: "APIClient")
                case .cannotConnectToHost:
                    logger.error("❌ Cannot connect to host - TCP connection failed", category: "APIClient")
                case .dnsLookupFailed:
                    logger.error("❌ DNS lookup failed - check network/DNS settings", category: "APIClient")
                case .timedOut:
                    logger.warning("⏱ Request timed out", category: "APIClient")
                case .notConnectedToInternet:
                    logger.error("❌ No internet connection", category: "APIClient")
                case .networkConnectionLost:
                    logger.error("❌ Network connection lost", category: "APIClient")
                default:
                    logger.warning("⚠️ URL error: \(urlError.code.rawValue) - \(urlError.localizedDescription)", category: "APIClient")
                }
            }
            throw APIError.networkError(error)
        }

        // Check response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        logger.info("Response status: \(httpResponse.statusCode)", category: "APIClient")
        
        switch httpResponse.statusCode {
        case 200...299:
            // Success - decode response
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            if let responseString = String(data: data, encoding: .utf8) {
                logger.debug("Response data (first 500 chars): \(responseString.prefix(500))", category: "APIClient")
            }
            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                logger.error("Decoding error: \(error)", category: "APIClient")
                if let decodingError = error as? DecodingError {
                    switch decodingError {
                    case .keyNotFound(let key, let context):
                        logger.error("Missing key: \(key.stringValue) at \(context.codingPath)", category: "APIClient")
                    case .typeMismatch(let type, let context):
                        logger.error("Type mismatch: expected \(type) at \(context.codingPath)", category: "APIClient")
                    case .valueNotFound(let type, let context):
                        logger.error("Value not found: \(type) at \(context.codingPath)", category: "APIClient")
                    case .dataCorrupted(let context):
                        logger.error("Data corrupted at \(context.codingPath): \(context.debugDescription)", category: "APIClient")
                    @unknown default:
                        logger.error("Unknown decoding error", category: "APIClient")
                    }
                }
                throw APIError.decodingError(error)
            }

        case 400:
            // Bad request - try to parse error
            if let errorResponse = try? JSONDecoder().decode(APIErrorResponse.self, from: data) {
                logger.error("Bad request error: \(errorResponse.error)", category: "APIClient")
                throw APIError.badRequest(errorResponse.error)
            }
            if let responseString = String(data: data, encoding: .utf8) {
                logger.error("Bad request response: \(responseString)", category: "APIClient")
            }
            throw APIError.badRequest("Bad request")

        case 401:
            logger.error("Unauthorized - check API key", category: "APIClient")
            throw APIError.unauthorized

        case 403:
            logger.error("Forbidden", category: "APIClient")
            throw APIError.forbidden

        case 404:
            logger.warning("Not found: \(endpoint)", category: "APIClient")
            throw APIError.notFound

        case 429:
            logger.warning("Rate limited", category: "APIClient")
            throw APIError.rateLimited

        case 500...599:
            if let responseString = String(data: data, encoding: .utf8) {
                logger.error("Server error response: \(responseString)", category: "APIClient")
            }
            throw APIError.serverError

        default:
            logger.error("Unknown error status: \(httpResponse.statusCode)", category: "APIClient")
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

    /// Get authentication headers (for use in custom requests)
    func getAuthHeaders() async throws -> [String: String]? {
        return try await authManager.getAuthHeaders()
    }

    // MARK: - Private Methods

    private func buildURL(endpoint: String, queryItems: [URLQueryItem]?) -> URL {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: true)!
        // Append endpoint to existing path, ensuring proper path joining
        let basePath = components.path
        if endpoint.hasPrefix("/") {
            components.path = basePath + endpoint
        } else {
            components.path = basePath + "/" + endpoint
        }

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
            return "Authentication required. Please check your API key in settings."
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
            return "Go to Settings and verify your API key is correct."
        case .rateLimited:
            return "Wait a moment before trying again."
        case .networkError:
            return "Check your internet connection and try again."
        default:
            return "Try again, or contact support if the problem persists."
        }
    }
}
