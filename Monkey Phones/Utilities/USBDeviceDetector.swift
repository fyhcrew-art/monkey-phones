//
//  USBDeviceDetector.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import Foundation

class USBDeviceDetector {
    static let shared = USBDeviceDetector()
    
    private init() {}
    
    /// Rileva tutti i dispositivi iOS collegati via USB usando idevice_id
    func detectDevices() async throws -> [String] {
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/local/bin/idevice_id")
            process.arguments = ["-l"]
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            process.terminationHandler = { process in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                
                let udids = output
                    .components(separatedBy: .newlines)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                
                continuation.resume(returning: udids)
            }
            
            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
    
    /// Ottiene informazioni dettagliate su un dispositivo specifico
    func getDeviceInfo(udid: String) async throws -> DeviceInfo {
        async let name = getDeviceName(udid: udid)
        async let model = getDeviceModel(udid: udid)
        async let iosVersion = getIOSVersion(udid: udid)
        async let batteryLevel = getBatteryLevel(udid: udid)
        
        return try await DeviceInfo(
            udid: udid,
            name: name,
            model: model,
            iosVersion: iosVersion,
            batteryLevel: batteryLevel
        )
    }
    
    private func getDeviceName(udid: String) async throws -> String {
        return try await runIdeviceCommand("ideviceinfo", arguments: ["-u", udid, "-k", "DeviceName"], defaultValue: "Unknown Device")
    }
    
    private func getDeviceModel(udid: String) async throws -> String {
        return try await runIdeviceCommand("ideviceinfo", arguments: ["-u", udid, "-k", "ProductType"], defaultValue: "Unknown")
    }
    
    private func getIOSVersion(udid: String) async throws -> String {
        return try await runIdeviceCommand("ideviceinfo", arguments: ["-u", udid, "-k", "ProductVersion"], defaultValue: "Unknown")
    }
    
    private func getBatteryLevel(udid: String) async throws -> Int {
        let levelString = try await runIdeviceCommand("ideviceinfo", arguments: ["-u", udid, "-k", "BatteryCurrentCapacity"], defaultValue: "0")
        return Int(levelString) ?? 0
    }
    
    private func runIdeviceCommand(_ command: String, arguments: [String], defaultValue: String) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/local/bin/\(command)")
            process.arguments = arguments
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            process.terminationHandler = { process in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
                
                continuation.resume(returning: trimmed.isEmpty ? defaultValue : trimmed)
            }
            
            do {
                try process.run()
            } catch {
                continuation.resume(returning: defaultValue)
            }
        }
    }
}

struct DeviceInfo {
    let udid: String
    let name: String
    let model: String
    let iosVersion: String
    let batteryLevel: Int
}

