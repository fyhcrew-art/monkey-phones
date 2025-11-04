//
//  DashboardView.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import SwiftUI
import AVFoundation

struct DashboardView: View {
    @StateObject private var deviceManager = DeviceManager()
    @StateObject private var quickTimeCapture = QuickTimeCapture()
    @State private var filter: DeviceFilter = .all
    @State private var showAddDevice = false
    @State private var showSettings = false
    @State private var showWizard = false
    
    var filteredDevices: [Device] {
        switch filter {
        case .all:
            return deviceManager.devices
        case .online:
            return deviceManager.devices.filter { $0.status == .online }
        case .offline:
            return deviceManager.devices.filter { $0.status == .offline }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Top toolbar
                toolbar
                
                Divider()
                
                // Device grid
                if filteredDevices.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 16),
                                GridItem(.flexible(), spacing: 16)
                            ],
                            spacing: 16
                        ) {
                            ForEach(filteredDevices) { device in
                                DeviceCardView(
                                    device: device,
                                    deviceManager: deviceManager,
                                    quickTimeCapture: quickTimeCapture
                                )
                            }
                        }
                        .padding(20)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle("Monkey Phones")
            .sheet(isPresented: $showAddDevice) {
                AddDeviceView(deviceManager: deviceManager)
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showWizard) {
                WizardView(isFirstLaunch: .constant(false)) {
                    showWizard = false
                }
            }
            .task {
                await deviceManager.refreshDevices()
            }
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        showWizard = true
                    } label: {
                        Label("Setup Wizard", systemImage: "wand.and.stars")
                    }
                }
            }
        }
    }
    
    // MARK: - Toolbar
    
    private var toolbar: some View {
        HStack(spacing: 12) {
            // Add Device button
            Button {
                showAddDevice = true
            } label: {
                Label("Add Device", systemImage: "plus.circle.fill")
            }
            .buttonStyle(.borderedProminent)
            
            Divider()
                .frame(height: 20)
            
            // Filters
            Picker("Filter", selection: $filter) {
                Text("All").tag(DeviceFilter.all)
                Text("Online").tag(DeviceFilter.online)
                Text("Offline").tag(DeviceFilter.offline)
            }
            .pickerStyle(.segmented)
            .frame(width: 220)
            
            Spacer()
            
            // Refresh button
            Button {
                Task {
                    await deviceManager.refreshDevices()
                }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .disabled(deviceManager.isLoading)
            
            // Settings button
            Button {
                showSettings = true
            } label: {
                Label("Settings", systemImage: "gear")
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(NSColor.windowBackgroundColor))
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "iphone.slash")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No Devices Found")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Connect an iOS device via USB and click 'Add Device' to get started.")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Button("Add Device") {
                showAddDevice = true
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

enum DeviceFilter {
    case all
    case online
    case offline
}



