//
//  WDACommand.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import Foundation

struct WDACommand: Codable {
    let action: WDAAction
    let parameters: [String: AnyCodable]
    
    enum WDAAction: String, Codable {
        case tap
        case swipe
        case pressButton
        case launchApp
        case getScreenshot
        case getStatus
    }
}

struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dictionary = try? container.decode([String: AnyCodable].self) {
            value = dictionary.mapValues { $0.value }
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode AnyCodable")
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dictionary as [String: Any]:
            try container.encode(dictionary.mapValues { AnyCodable($0) })
        default:
            throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: container.codingPath, debugDescription: "Cannot encode AnyCodable"))
        }
    }
}

// WDA API Response Models
struct WDASessionResponse: Codable {
    let sessionId: String
    let value: WDASessionValue
    
    enum CodingKeys: String, CodingKey {
        case sessionId
        case value
    }
}

struct WDASessionValue: Codable {
    let sessionId: String?
}

struct WDATapRequest: Codable {
    let x: Double
    let y: Double
}

struct WDASwipeRequest: Codable {
    let fromX: Double
    let fromY: Double
    let toX: Double
    let toY: Double
    let duration: Double?
}

struct WDAPressButtonRequest: Codable {
    let name: String
}

struct WDALaunchAppRequest: Codable {
    let bundleId: String
}



