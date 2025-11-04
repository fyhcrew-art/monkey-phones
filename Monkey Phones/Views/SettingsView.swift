//
//  SettingsView.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import SwiftUI

struct SettingsView: View {
    @State private var config = ConfigManager.shared.loadConfiguration()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Settings")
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
            
            // Settings content
            Form {
                Section("Code Signing") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Team ID")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        TextField("ABC123XYZ4", text: $config.teamID)
                            .textFieldStyle(.roundedBorder)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Bundle ID")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        TextField("com.facebook.WebDriverAgentRunner", text: $config.bundleID)
                            .textFieldStyle(.roundedBorder)
                    }
                }
                
                Section("WDA Configuration") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Base Port")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        TextField("8100", value: $config.wdaBasePort, format: .number)
                            .textFieldStyle(.roundedBorder)
                    }
                    
                    Toggle("Auto Start WDA", isOn: $config.autoStartWDA)
                }
                
                Section("Video Settings") {
                    Picker("Quality", selection: $config.videoQuality) {
                        ForEach(VideoQuality.allCases, id: \.self) { quality in
                            Text(quality.rawValue).tag(quality)
                        }
                    }
                    
                    Picker("Frame Rate", selection: $config.videoFramerate) {
                        ForEach(VideoFramerate.allCases, id: \.self) { fps in
                            Text(fps.rawValue).tag(fps)
                        }
                    }
                }
                
                Section("Appearance") {
                    Picker("Theme", selection: $config.theme) {
                        ForEach(AppTheme.allCases, id: \.self) { theme in
                            Text(theme.rawValue.capitalized).tag(theme)
                        }
                    }
                }
                
                Section("Device Management") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Max Devices")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        TextField("15", value: $config.maxDevices, format: .number)
                            .textFieldStyle(.roundedBorder)
                    }
                }
            }
            .formStyle(.grouped)
            
            // Footer
            Divider()
            
            HStack {
                Spacer()
                
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)
                
                Button("Save") {
                    saveSettings()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .frame(width: 600, height: 700)
    }
    
    private func saveSettings() {
        do {
            try ConfigManager.shared.saveConfiguration(config)
            dismiss()
        } catch {
            print("Failed to save settings: \(error)")
        }
    }
}



