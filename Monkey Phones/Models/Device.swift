//
//  Device.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import Foundation

struct Device: Identifiable, Codable, Equatable {
    let id: UUID
    var udid: String
    var name: String
    var model: String
    var iosVersion: String
    var batteryLevel: Int
    var status: DeviceStatus
    var wdaPort: Int
    var wdaSessionId: String?
    var isWDARunning: Bool
    var lastSeen: Date
    var isSelected: Bool
    
    init(id: UUID = UUID(), udid: String, name: String, model: String, iosVersion: String, batteryLevel: Int = 0, status: DeviceStatus = .offline, wdaPort: Int = 8100, wdaSessionId: String? = nil, isWDARunning: Bool = false, lastSeen: Date = Date(), isSelected: Bool = false) {
        self.id = id
        self.udid = udid
        self.name = name
        self.model = model
        self.iosVersion = iosVersion
        self.batteryLevel = batteryLevel
        self.status = status
        self.wdaPort = wdaPort
        self.wdaSessionId = wdaSessionId
        self.isWDARunning = isWDARunning
        self.lastSeen = lastSeen
        self.isSelected = isSelected
    }
}

enum DeviceStatus: String, Codable {
    case online
    case offline
    case busy
    case error
}



