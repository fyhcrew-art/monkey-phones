//
//  DeviceCardView.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import SwiftUI
import AVFoundation
import AppKit

struct DeviceCardView: View {
    let device: Device
    @ObservedObject var deviceManager: DeviceManager
    @ObservedObject var quickTimeCapture: QuickTimeCapture
    
    @State private var previewLayer: AVCaptureVideoPreviewLayer?
    @State private var isCapturing = false
    @State private var showDeviceSettings = false
    @State private var deviceSize = CGSize(width: 375, height: 812) // iPhone default size
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Device header
            deviceHeader
            
            // Screen preview
            screenPreview
                .frame(height: 300)
                .background(Color.black)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(borderColor, lineWidth: 2)
                )
                .onTapGesture { location in
                    handleTap(at: location)
                }
                .gesture(
                    DragGesture(minimumDistance: 10)
                        .onEnded { value in
                            handleSwipe(from: value.startLocation, to: value.location)
                        }
                )
            
            // Quick actions
            quickActionsBar
            
            // Device info
            deviceInfo
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(16)
        .shadow(radius: 4)
        .onAppear {
            startCapture()
        }
        .onDisappear {
            stopCapture()
        }
        .sheet(isPresented: $showDeviceSettings) {
            DeviceSettingsView(device: device, deviceManager: deviceManager)
        }
    }
    
    // MARK: - Device Header
    
    private var deviceHeader: some View {
        HStack {
            // Status indicator
            Circle()
                .fill(statusColor)
                .frame(width: 10, height: 10)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(device.name)
                    .font(.headline)
                
                Text(device.udid)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Battery indicator
            HStack(spacing: 4) {
                Image(systemName: batteryIcon)
                    .foregroundColor(batteryColor)
                Text("\(device.batteryLevel)%")
                    .font(.caption)
            }
        }
    }
    
    // MARK: - Screen Preview
    
    private var screenPreview: some View {
        Group {
            if isCapturing, let layer = previewLayer {
                PreviewLayerView(layer: layer)
            } else {
                VStack {
                    Image(systemName: "iphone")
                        .font(.system(size: 40))
                        .foregroundColor(.white.opacity(0.5))
                    
                    Text("Connecting...")
                        .foregroundColor(.white.opacity(0.7))
                }
            }
        }
    }
    
    // MARK: - Quick Actions Bar
    
    private var quickActionsBar: some View {
        HStack(spacing: 12) {
            QuickActionButton(icon: "house.fill", label: "Home") {
                pressHome()
            }
            
            QuickActionButton(icon: "camera.fill", label: "Instagram") {
                launchInstagram()
            }
            
            QuickActionButton(icon: "folder.fill", label: "Drive") {
                launchDrive()
            }
            
            Spacer()
            
            QuickActionButton(icon: "arrow.clockwise", label: "Restart WDA") {
                restartWDA()
            }
            
            QuickActionButton(icon: "gearshape.fill", label: "Device") {
                showDeviceSettings = true
            }
        }
    }
    
    // MARK: - Device Info
    
    private var deviceInfo: some View {
        VStack(alignment: .leading, spacing: 8) {
            InfoRow(label: "Model", value: device.model)
            InfoRow(label: "iOS Version", value: device.iosVersion)
            InfoRow(label: "WDA Port", value: "\(device.wdaPort)")
            InfoRow(label: "WDA Status", value: device.isWDARunning ? "Running" : "Not Running")
            InfoRow(label: "Status", value: device.status.rawValue.capitalized)
        }
        .font(.caption)
        .foregroundColor(.secondary)
    }
    
    // MARK: - Computed Properties
    
    private var statusColor: Color {
        switch device.status {
        case .online:
            return .green
        case .offline:
            return .red
        case .busy:
            return .yellow
        case .error:
            return .orange
        }
    }
    
    private var borderColor: Color {
        statusColor
    }
    
    private var batteryIcon: String {
        if device.batteryLevel > 75 {
            return "battery.100"
        } else if device.batteryLevel > 50 {
            return "battery.75"
        } else if device.batteryLevel > 25 {
            return "battery.50"
        } else {
            return "battery.25"
        }
    }
    
    private var batteryColor: Color {
        if device.batteryLevel > 50 {
            return .green
        } else if device.batteryLevel > 25 {
            return .yellow
        } else {
            return .red
        }
    }
    
    // MARK: - Methods
    
    private func startCapture() {
        Task {
            do {
                try await quickTimeCapture.startCapture(for: device)
                await MainActor.run {
                    previewLayer = quickTimeCapture.getPreviewLayer(for: device)
                    isCapturing = true
                }
            } catch {
                print("Failed to start capture: \(error)")
            }
        }
    }
    
    private func stopCapture() {
        quickTimeCapture.stopCapture(for: device)
        isCapturing = false
        previewLayer = nil
    }
    
    private func handleTap(at location: CGPoint) {
        let previewSize = CGSize(width: 400, height: 300)
        let devicePoint = CoordinateMapper.mapPreviewToDevice(
            previewPoint: location,
            previewSize: previewSize,
            deviceSize: deviceSize
        )
        
        Task {
            do {
                try await WDAService.shared.tap(device: device, x: Double(devicePoint.x), y: Double(devicePoint.y))
            } catch {
                print("Failed to tap: \(error)")
            }
        }
    }
    
    private func handleSwipe(from start: CGPoint, to end: CGPoint) {
        let previewSize = CGSize(width: 400, height: 300)
        let startPoint = CoordinateMapper.mapPreviewToDevice(
            previewPoint: start,
            previewSize: previewSize,
            deviceSize: deviceSize
        )
        let endPoint = CoordinateMapper.mapPreviewToDevice(
            previewPoint: end,
            previewSize: previewSize,
            deviceSize: deviceSize
        )
        
        Task {
            do {
                try await WDAService.shared.swipe(
                    device: device,
                    fromX: Double(startPoint.x),
                    fromY: Double(startPoint.y),
                    toX: Double(endPoint.x),
                    toY: Double(endPoint.y)
                )
            } catch {
                print("Failed to swipe: \(error)")
            }
        }
    }
    
    private func pressHome() {
        Task {
            do {
                try await WDAService.shared.pressButton(device: device, name: "home")
            } catch {
                print("Failed to press home: \(error)")
            }
        }
    }
    
    private func launchInstagram() {
        Task {
            do {
                try await WDAService.shared.launchApp(device: device, bundleId: "com.burbn.instagram")
            } catch {
                print("Failed to launch Instagram: \(error)")
            }
        }
    }
    
    private func launchDrive() {
        Task {
            do {
                try await WDAService.shared.launchApp(device: device, bundleId: "com.google.Drive")
            } catch {
                print("Failed to launch Drive: \(error)")
            }
        }
    }
    
    private func restartWDA() {
        Task {
            do {
                // Prima verifica se WDA è in esecuzione
                let isRunning = await checkWDAServerRunning(port: device.wdaPort)
                if !isRunning {
                    // WDA non è in esecuzione, mostra errore
                    await MainActor.run {
                        print("WDA is not running on port \(device.wdaPort). Please install and start WDA first.")
                    }
                    return
                }
                
                await WDAService.shared.deleteSession(for: device)
                _ = try await WDAService.shared.createSession(for: device)
            } catch {
                await MainActor.run {
                    print("Failed to restart WDA: \(error.localizedDescription)")
                }
            }
        }
    }
    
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
}

// MARK: - Supporting Views

struct QuickActionButton: View {
    let icon: String
    let label: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title3)
                Text(label)
                    .font(.caption2)
            }
            .frame(width: 60, height: 50)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label + ":")
                .fontWeight(.medium)
            Text(value)
        }
    }
}

struct PreviewLayerView: NSViewRepresentable {
    let layer: AVCaptureVideoPreviewLayer
    
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        view.layer = layer
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        nsView.layer = layer
    }
}

