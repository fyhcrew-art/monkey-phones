//
//  DeviceManager.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import Foundation
import Combine

@MainActor
class DeviceManager: ObservableObject {
    @Published var devices: [Device] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let configManager = ConfigManager.shared
    private let usbDetector = USBDeviceDetector.shared
    private var refreshTimer: Timer?
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        loadDevices()
        startAutoRefresh()
    }
    
    deinit {
        refreshTimer?.invalidate()
    }
    
    // MARK: - Device Management
    
    func loadDevices() {
        devices = configManager.loadDevices()
    }
    
    func saveDevices() {
        do {
            try configManager.saveDevices(devices)
        } catch {
            errorMessage = "Failed to save devices: \(error.localizedDescription)"
        }
    }
    
    func refreshDevices() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let udids = try await usbDetector.detectDevices()
            
            // Aggiorna dispositivi esistenti
            for udid in udids {
                if let index = devices.firstIndex(where: { $0.udid == udid }) {
                    // Aggiorna info dispositivo
                    let info = try await usbDetector.getDeviceInfo(udid: udid)
                    var device = devices[index]
                    device.name = info.name
                    device.model = info.model
                    device.iosVersion = info.iosVersion
                    device.batteryLevel = info.batteryLevel
                    device.lastSeen = Date()
                    
                    // Verifica se WDA è realmente in esecuzione
                    let isWDARunning = await checkWDAServerRunning(port: device.wdaPort)
                    device.isWDARunning = isWDARunning
                    device.status = isWDARunning ? .online : .offline
                    
                    devices[index] = device
                    try configManager.updateDevice(device)
                } else {
                    // Aggiungi nuovo dispositivo
                    let info = try await usbDetector.getDeviceInfo(udid: udid)
                    let port = calculateNextPort()
                    let isWDARunning = await checkWDAServerRunning(port: port)
                    
                    let newDevice = Device(
                        udid: udid,
                        name: info.name,
                        model: info.model,
                        iosVersion: info.iosVersion,
                        batteryLevel: info.batteryLevel,
                        status: isWDARunning ? .online : .offline,
                        wdaPort: port,
                        isWDARunning: isWDARunning
                    )
                    devices.append(newDevice)
                    try configManager.addDevice(newDevice)
                }
            }
            
            // Marca come offline i dispositivi non più collegati
            for index in devices.indices {
                if !udids.contains(devices[index].udid) {
                    devices[index].status = .offline
                }
            }
            
            saveDevices()
        } catch {
            errorMessage = "Failed to refresh devices: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func addDevice(udid: String) async throws {
        let info = try await usbDetector.getDeviceInfo(udid: udid)
        let newDevice = Device(
            udid: udid,
            name: info.name,
            model: info.model,
            iosVersion: info.iosVersion,
            batteryLevel: info.batteryLevel,
            status: .online,
            wdaPort: calculateNextPort()
        )
        
        devices.append(newDevice)
        try configManager.addDevice(newDevice)
    }
    
    func removeDevice(_ device: Device) {
        devices.removeAll { $0.id == device.id }
        do {
            try configManager.removeDevice(udid: device.udid)
        } catch {
            errorMessage = "Failed to remove device: \(error.localizedDescription)"
        }
    }
    
    func updateDevice(_ device: Device) {
        if let index = devices.firstIndex(where: { $0.id == device.id }) {
            devices[index] = device
            do {
                try configManager.updateDevice(device)
            } catch {
                errorMessage = "Failed to update device: \(error.localizedDescription)"
            }
        }
    }
    
    // MARK: - Port Management
    
    private func calculateNextPort() -> Int {
        let config = configManager.loadConfiguration()
        let basePort = config.wdaBasePort
        let usedPorts = Set(devices.map { $0.wdaPort })
        
        for offset in 0..<config.maxDevices {
            let port = basePort + offset
            if !usedPorts.contains(port) {
                return port
            }
        }
        
        return basePort + devices.count
    }
    
    // MARK: - WDA Check
    
    private func checkWDAServerRunning(port: Int) async -> Bool {
        let url = URL(string: "http://localhost:\(port)/status")!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 2.0
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            return (response as? HTTPURLResponse)?.statusCode == 200
        } catch {
            return false
        }
    }
    
    // MARK: - Auto Refresh
    
    private func startAutoRefresh() {
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.refreshDevices()
            }
        }
    }
    
    func stopAutoRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }
}

