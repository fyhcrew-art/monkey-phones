//
//  AddDeviceView.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import SwiftUI

struct AddDeviceView: View {
    @ObservedObject var deviceManager: DeviceManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var availableDevices: [String] = []
    @State private var isLoading = false
    @State private var selectedUDID: String?
    @State private var errorMessage: String?
    @State private var showError = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Add Device")
                .font(.title)
                .fontWeight(.bold)
                .padding()
            
            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if availableDevices.isEmpty {
                emptyState
            } else {
                deviceList
            }
            
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)
                
                Spacer()
                
                Button("Add Device") {
                    addSelectedDevice()
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedUDID == nil)
            }
            .padding()
        }
        .frame(width: 500, height: 400)
        .task {
            await loadAvailableDevices()
        }
        .alert("Error", isPresented: $showError) {
            Button("OK") { }
        } message: {
            if let error = errorMessage {
                Text(error)
            }
        }
    }
    
    // MARK: - Device List
    
    private var deviceList: some View {
        List(availableDevices, id: \.self, selection: $selectedUDID) { udid in
            DeviceRow(udid: udid, isSelected: selectedUDID == udid)
                .tag(udid)
        }
        .listStyle(.sidebar)
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "iphone.slash")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            
            Text("No Devices Found")
                .font(.headline)
            
            Text("Connect an iOS device via USB and make sure it's unlocked.")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Refresh") {
                Task {
                    await loadAvailableDevices()
                }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Methods
    
    private func loadAvailableDevices() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let udids = try await USBDeviceDetector.shared.detectDevices()
            await MainActor.run {
                availableDevices = udids.filter { udid in
                    !deviceManager.devices.contains { $0.udid == udid }
                }
                isLoading = false
            }
        } catch {
            await MainActor.run {
                errorMessage = "Failed to detect devices: \(error.localizedDescription)"
                showError = true
                isLoading = false
            }
        }
    }
    
    private func addSelectedDevice() {
        guard let udid = selectedUDID else { return }
        
        Task {
            do {
                try await deviceManager.addDevice(udid: udid)
                await MainActor.run {
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to add device: \(error.localizedDescription)"
                    showError = true
                }
            }
        }
    }
}

// MARK: - Device Row

struct DeviceRow: View {
    let udid: String
    let isSelected: Bool
    
    var body: some View {
        HStack {
            Image(systemName: "iphone")
                .foregroundColor(.accentColor)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(udid)
                    .font(.body)
                
                Text("iOS Device")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.accentColor)
            }
        }
        .padding(.vertical, 4)
    }
}



