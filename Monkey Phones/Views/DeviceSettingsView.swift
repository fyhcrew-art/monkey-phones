//
//  DeviceSettingsView.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import SwiftUI

struct DeviceSettingsView: View {
    let device: Device
    @ObservedObject var deviceManager: DeviceManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var isInstallingWDA = false
    @State private var isLaunchingWDA = false
    @State private var installProgress = ""
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Device Settings")
                    .font(.title)
                    .fontWeight(.bold)
                
                Spacer()
                
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()
            
            Divider()
            
            // Content
            Form {
                Section("Device Information") {
                    InfoRow(label: "Name", value: device.name)
                    InfoRow(label: "UDID", value: device.udid)
                    InfoRow(label: "Model", value: device.model)
                    InfoRow(label: "iOS Version", value: device.iosVersion)
                    InfoRow(label: "Battery", value: "\(device.batteryLevel)%")
                    InfoRow(label: "WDA Port", value: "\(device.wdaPort)")
                }
                
                Section("WebDriverAgent") {
                    Button {
                        installWDA()
                    } label: {
                        HStack {
                            if isInstallingWDA {
                                ProgressView()
                                    .scaleEffect(0.7)
                            } else {
                                Image(systemName: "arrow.down.circle.fill")
                            }
                            Text("Install WDA")
                        }
                    }
                    .disabled(isInstallingWDA)
                    
                    Button {
                        launchWDA()
                    } label: {
                        HStack {
                            if isLaunchingWDA {
                                ProgressView()
                                    .scaleEffect(0.7)
                            } else {
                                Image(systemName: "play.circle.fill")
                            }
                            Text("Launch WDA")
                        }
                    }
                    .disabled(isInstallingWDA || isLaunchingWDA)
                    
                    if !installProgress.isEmpty {
                        Text(installProgress)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Section("Actions") {
                    Button(role: .destructive) {
                        deviceManager.removeDevice(device)
                        dismiss()
                    } label: {
                        Label("Remove Device", systemImage: "trash")
                    }
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 500, height: 600)
        .alert("Error", isPresented: $showError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }
    
    private func installWDA() {
        isInstallingWDA = true
        installProgress = "Checking if WDA is installed..."
        
        Task {
            do {
                let config = ConfigManager.shared.loadConfiguration()
                let isInstalled = await WDAInstaller.shared.isWDAInstalled(udid: device.udid)
                
                if !isInstalled {
                    await MainActor.run {
                        installProgress = "WDA not installed. Building and installing..."
                    }
                    
                    // Build e installa WDA
                    await MainActor.run {
                        installProgress = "Building WDA (this may take a few minutes)..."
                    }
                    
                    try await WDAInstaller.shared.buildAndSignWDA(
                        teamID: config.teamID,
                        bundleID: config.bundleID,
                        udid: device.udid
                    )
                    
                    await MainActor.run {
                        installProgress = "Build complete. Installing on device..."
                    }
                    
                    try await WDAInstaller.shared.installWDA(udid: device.udid)
                    
                    await MainActor.run {
                        installProgress = "WDA installed successfully!"
                        isInstallingWDA = false
                    }
                } else {
                    await MainActor.run {
                        installProgress = "WDA is already installed."
                        isInstallingWDA = false
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                    installProgress = ""
                    isInstallingWDA = false
                }
            }
        }
    }
    
    private func launchWDA() {
        isLaunchingWDA = true
        installProgress = "Launching WDA on device..."
        
        Task {
            do {
                let config = ConfigManager.shared.loadConfiguration()
                try await WDAInstaller.shared.launchWDA(udid: device.udid, bundleID: config.bundleID)
                
                await MainActor.run {
                    installProgress = "WDA launched! Waiting for server to start..."
                    isLaunchingWDA = false
                    
                    // Aspetta un po' e poi verifica che WDA sia in esecuzione
                    Task {
                        try? await Task.sleep(nanoseconds: 3_000_000_000) // 3 secondi
                        await deviceManager.refreshDevices()
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                    installProgress = ""
                    isLaunchingWDA = false
                }
            }
        }
    }
}

