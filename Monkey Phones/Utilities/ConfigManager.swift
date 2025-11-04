//
//  ConfigManager.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import Foundation

class ConfigManager {
    static let shared = ConfigManager()
    
    private let fileManager = FileManager.default
    private var appSupportURL: URL {
        fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MonkeyPhones")
    }
    
    private var configURL: URL {
        appSupportURL.appendingPathComponent("config.json")
    }
    
    private var devicesURL: URL {
        appSupportURL.appendingPathComponent("devices.json")
    }
    
    private init() {
        createAppSupportDirectoryIfNeeded()
    }
    
    private func createAppSupportDirectoryIfNeeded() {
        if !fileManager.fileExists(atPath: appSupportURL.path) {
            try? fileManager.createDirectory(at: appSupportURL, withIntermediateDirectories: true)
        }
    }
    
    // MARK: - Configuration Management
    
    func loadConfiguration() -> AppConfiguration {
        guard let data = try? Data(contentsOf: configURL),
              let config = try? JSONDecoder().decode(AppConfiguration.self, from: data) else {
            return AppConfiguration()
        }
        return config
    }
    
    func saveConfiguration(_ config: AppConfiguration) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(config)
        try data.write(to: configURL)
    }
    
    // MARK: - Device Management
    
    func loadDevices() -> [Device] {
        guard let data = try? Data(contentsOf: devicesURL),
              let devices = try? JSONDecoder().decode([Device].self, from: data) else {
            return []
        }
        return devices
    }
    
    func saveDevices(_ devices: [Device]) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(devices)
        try data.write(to: devicesURL)
    }
    
    func addDevice(_ device: Device) throws {
        var devices = loadDevices()
        if !devices.contains(where: { $0.udid == device.udid }) {
            devices.append(device)
            try saveDevices(devices)
        }
    }
    
    func removeDevice(udid: String) throws {
        var devices = loadDevices()
        devices.removeAll { $0.udid == udid }
        try saveDevices(devices)
    }
    
    func updateDevice(_ device: Device) throws {
        var devices = loadDevices()
        if let index = devices.firstIndex(where: { $0.udid == device.udid }) {
            devices[index] = device
            try saveDevices(devices)
        }
    }
}



