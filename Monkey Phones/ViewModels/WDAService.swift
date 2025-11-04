//
//  WDAService.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import Foundation
import Combine

class WDAService: ObservableObject {
    static let shared = WDAService()
    
    private var sessions: [String: String] = [:] // [udid: sessionId]
    private let sessionQueue = DispatchQueue(label: "com.monkeyphones.wda.session", attributes: .concurrent)
    
    private init() {}
    
    // MARK: - Session Management
    
    func createSession(for device: Device) async throws -> String {
        let url = URL(string: "http://localhost:\(device.wdaPort)/session")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let capabilities: [String: Any] = [
            "capabilities": [
                "firstMatch": [
                    [
                        "bundleId": "com.facebook.WebDriverAgentRunner",
                        "platformName": "iOS"
                    ]
                ]
            ]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: capabilities)
        request.timeoutInterval = 30.0
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw WDAServiceError.sessionCreationFailed
        }
        
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let value = json["value"] as? [String: Any],
              let sessionId = value["sessionId"] as? String else {
            throw WDAServiceError.sessionCreationFailed
        }
        
        sessionQueue.async(flags: .barrier) {
            self.sessions[device.udid] = sessionId
        }
        
        return sessionId
    }
    
    func getSession(for device: Device) async throws -> String {
        if let existingSession = sessionQueue.sync(execute: { sessions[device.udid] }) {
            // Verifica se la sessione è ancora valida
            if await isSessionValid(device: device, sessionId: existingSession) {
                return existingSession
            }
        }
        
        // Crea una nuova sessione
        return try await createSession(for: device)
    }
    
    private func isSessionValid(device: Device, sessionId: String) async -> Bool {
        let url = URL(string: "http://localhost:\(device.wdaPort)/session/\(sessionId)/status")!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            return (response as? HTTPURLResponse)?.statusCode == 200
        } catch {
            return false
        }
    }
    
    func deleteSession(for device: Device) async {
        guard let sessionId = sessionQueue.sync(execute: { sessions[device.udid] }) else {
            return
        }
        
        let url = URL(string: "http://localhost:\(device.wdaPort)/session/\(sessionId)")!
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        
        _ = try? await URLSession.shared.data(for: request)
        
        sessionQueue.async(flags: .barrier) {
            self.sessions.removeValue(forKey: device.udid)
        }
    }
    
    // MARK: - WDA Commands
    
    func tap(device: Device, x: Double, y: Double) async throws {
        let sessionId = try await getSession(for: device)
        let url = URL(string: "http://localhost:\(device.wdaPort)/session/\(sessionId)/wda/tap/0")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let tapRequest = WDATapRequest(x: x, y: y)
        request.httpBody = try JSONEncoder().encode(tapRequest)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw WDAServiceError.commandFailed("Tap failed")
        }
    }
    
    func swipe(device: Device, fromX: Double, fromY: Double, toX: Double, toY: Double, duration: Double = 0.5) async throws {
        let sessionId = try await getSession(for: device)
        let url = URL(string: "http://localhost:\(device.wdaPort)/session/\(sessionId)/wda/dragfromtoforduration")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let swipeRequest = WDASwipeRequest(fromX: fromX, fromY: fromY, toX: toX, toY: toY, duration: duration)
        request.httpBody = try JSONEncoder().encode(swipeRequest)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw WDAServiceError.commandFailed("Swipe failed")
        }
    }
    
    func pressButton(device: Device, name: String) async throws {
        let sessionId = try await getSession(for: device)
        let url = URL(string: "http://localhost:\(device.wdaPort)/session/\(sessionId)/wda/pressButton")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let buttonRequest = WDAPressButtonRequest(name: name)
        request.httpBody = try JSONEncoder().encode(buttonRequest)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw WDAServiceError.commandFailed("Press button failed")
        }
    }
    
    func launchApp(device: Device, bundleId: String) async throws {
        let sessionId = try await getSession(for: device)
        let url = URL(string: "http://localhost:\(device.wdaPort)/session/\(sessionId)/wda/apps/launch")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let launchRequest = WDALaunchAppRequest(bundleId: bundleId)
        request.httpBody = try JSONEncoder().encode(launchRequest)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw WDAServiceError.commandFailed("Launch app failed")
        }
    }
    
    func getScreenshot(device: Device) async throws -> Data {
        let sessionId = try await getSession(for: device)
        let url = URL(string: "http://localhost:\(device.wdaPort)/session/\(sessionId)/screenshot")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw WDAServiceError.commandFailed("Screenshot failed")
        }
        
        // WDA restituisce screenshot in base64
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let base64String = json["value"] as? String,
           let imageData = Data(base64Encoded: base64String) {
            return imageData
        }
        
        throw WDAServiceError.commandFailed("Invalid screenshot format")
    }
}

enum WDAServiceError: LocalizedError {
    case sessionCreationFailed
    case commandFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .sessionCreationFailed:
            return "Failed to create WDA session"
        case .commandFailed(let message):
            return message
        }
    }
}

