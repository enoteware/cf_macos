//
//  AnyCodable.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

/// A type-erased Codable value that can hold any Codable type
struct AnyCodable: Codable, Hashable {
    private let value: Any
    private let encodeFunc: (Encoder) throws -> Void
    private let decodeFunc: (Decoder) throws -> AnyCodable

    init<T: Codable>(_ value: T) {
        self.value = value
        self.encodeFunc = { encoder in
            try value.encode(to: encoder)
        }
        self.decodeFunc = { decoder in
            try AnyCodable(T(from: decoder))
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        // Try different types in order of preference
        if let intValue = try? container.decode(Int.self) {
            self.init(intValue)
        } else if let doubleValue = try? container.decode(Double.self) {
            self.init(doubleValue)
        } else if let boolValue = try? container.decode(Bool.self) {
            self.init(boolValue)
        } else if let stringValue = try? container.decode(String.self) {
            self.init(stringValue)
        } else if let arrayValue = try? container.decode([AnyCodable].self) {
            self.init(arrayValue)
        } else if let dictValue = try? container.decode([String: AnyCodable].self) {
            self.init(dictValue)
        } else {
            // Fallback to string representation
            let stringValue = try container.decode(String.self)
            self.init(stringValue)
        }
    }

    func encode(to encoder: Encoder) throws {
        try encodeFunc(encoder)
    }

    // Type casting accessors
    var intValue: Int? { value as? Int }
    var doubleValue: Double? { value as? Double }
    var boolValue: Bool? { value as? Bool }
    var stringValue: String? { value as? String }
    var arrayValue: [AnyCodable]? { value as? [AnyCodable] }
    var dictionaryValue: [String: AnyCodable]? { value as? [String: AnyCodable] }

    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        if let hashable = value as? any Hashable {
            hasher.combine(hashable)
        } else {
            // Fallback - not ideal but necessary
            hasher.combine(String(describing: value))
        }
    }

    static func == (lhs: AnyCodable, rhs: AnyCodable) -> Bool {
        // Basic equality check - could be improved
        String(describing: lhs.value) == String(describing: rhs.value)
    }
}