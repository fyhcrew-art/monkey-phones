//
//  WizardView.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import SwiftUI

struct WizardView: View {
    @State private var currentStep = 0
    @State private var config = AppConfiguration()
    @State private var isCheckingDependencies = false
    @State private var dependenciesStatus: DependenciesStatus?
    @State private var isDownloadingWDA = false
    @State private var wdaDownloadProgress: String = ""
    @State private var errorMessage: String?
    @State private var showError = false
    
    @Binding var isFirstLaunch: Bool
    let onComplete: () -> Void
    
    private let steps = ["Dependencies", "WDA Setup", "Code Signing", "Complete"]
    
    var body: some View {
        VStack(spacing: 30) {
            // Progress indicator
            HStack {
                ForEach(0..<steps.count, id: \.self) { index in
                    Circle()
                        .fill(index <= currentStep ? Color.accentColor : Color.gray.opacity(0.3))
                        .frame(width: 12, height: 12)
                    
                    if index < steps.count - 1 {
                        Rectangle()
                            .fill(index < currentStep ? Color.accentColor : Color.gray.opacity(0.3))
                            .frame(height: 2)
                    }
                }
            }
            .padding()
            
            // Step title
            Text(steps[currentStep])
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding()
            
            // Step content
            Group {
                switch currentStep {
                case 0:
                    dependenciesStep
                case 1:
                    wdaSetupStep
                case 2:
                    codeSigningStep
                case 3:
                    completeStep
                default:
                    EmptyView()
                }
            }
            .frame(maxWidth: 600)
            .padding()
            
            // Navigation buttons
            HStack {
                if currentStep > 0 {
                    Button("Previous") {
                        withAnimation {
                            currentStep -= 1
                        }
                    }
                }
                
                Spacer()
                
                if currentStep < steps.count - 1 {
                    Button("Next") {
                        withAnimation {
                            handleNextStep()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isCheckingDependencies || isDownloadingWDA)
                } else {
                    Button("Get Started") {
                        saveConfiguration()
                        onComplete()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
        }
        .frame(width: 800, height: 600)
        .alert("Error", isPresented: $showError) {
            Button("OK") { }
        } message: {
            if let error = errorMessage {
                Text(error)
            }
        }
    }
    
    // MARK: - Step 1: Dependencies
    
    private var dependenciesStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Checking required dependencies...")
                .font(.headline)
            
            if isCheckingDependencies {
                ProgressView()
                    .frame(maxWidth: .infinity)
            } else if let status = dependenciesStatus {
                VStack(alignment: .leading, spacing: 12) {
                    DependencyRow(name: "Homebrew", isInstalled: status.homebrew)
                    DependencyRow(name: "libimobiledevice", isInstalled: status.libimobiledevice)
                    DependencyRow(name: "ideviceinstaller", isInstalled: status.ideviceinstaller)
                    DependencyRow(name: "ios-deploy", isInstalled: status.iosDeploy)
                }
                
                if !status.allInstalled {
                    Text("Please install missing dependencies using Homebrew:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("brew install libimobiledevice ideviceinstaller ios-deploy")
                        .font(.system(.body, design: .monospaced))
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                }
            }
            
            Button("Check Again") {
                checkDependencies()
            }
            .disabled(isCheckingDependencies)
        }
        .onAppear {
            checkDependencies()
        }
    }
    
    // MARK: - Step 2: WDA Setup
    
    private var wdaSetupStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("WebDriverAgent Setup")
                .font(.headline)
            
            Text("WebDriverAgent is required for device automation. We'll download and build it for you.")
                .foregroundColor(.secondary)
            
            if isDownloadingWDA {
                VStack {
                    ProgressView()
                    if !wdaDownloadProgress.isEmpty {
                        Text(wdaDownloadProgress)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding()
                    }
                }
                .frame(maxWidth: .infinity)
            } else {
                Button("Download & Build WDA") {
                    downloadWDA()
                }
                .buttonStyle(.borderedProminent)
                .disabled(isDownloadingWDA)
            }
            
            if !wdaDownloadProgress.isEmpty && !isDownloadingWDA {
                Text(wdaDownloadProgress)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top)
            }
        }
    }
    
    // MARK: - Step 3: Code Signing
    
    private var codeSigningStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Code Signing Configuration")
                .font(.headline)
            
            Text("Enter your Apple Developer Team ID and Bundle ID for WebDriverAgent.")
                .foregroundColor(.secondary)
            
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Team ID")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    TextField("ABC123XYZ4", text: $config.teamID)
                        .textFieldStyle(.roundedBorder)
                        .help("Your 10-character Apple Developer Team ID")
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Bundle ID")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    TextField("com.facebook.WebDriverAgentRunner", text: $config.bundleID)
                        .textFieldStyle(.roundedBorder)
                        .help("Bundle identifier for WebDriverAgent")
                }
            }
        }
    }
    
    // MARK: - Step 4: Complete
    
    private var completeStep: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .resizable()
                .frame(width: 80, height: 80)
                .foregroundColor(.green)
            
            Text("Setup Complete!")
                .font(.title)
                .fontWeight(.bold)
            
            Text("You're all set! You can now start managing your iOS devices.")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
    }
    
    // MARK: - Helper Methods
    
    private func checkDependencies() {
        isCheckingDependencies = true
        Task {
            let homebrew = await checkDependency("brew")
            let libimobiledevice = await checkDependency("idevice_id")
            let ideviceinstaller = await checkDependency("ideviceinstaller")
            let iosDeploy = await checkDependency("ios-deploy")
            
            await MainActor.run {
                dependenciesStatus = DependenciesStatus(
                    homebrew: homebrew,
                    libimobiledevice: libimobiledevice,
                    ideviceinstaller: ideviceinstaller,
                    iosDeploy: iosDeploy
                )
                isCheckingDependencies = false
            }
        }
    }
    
    private func checkDependency(_ command: String) async -> Bool {
        // Prima verifica i percorsi comuni di Homebrew
        let commonPaths: [String]
        
        if command == "brew" {
            // Percorsi comuni per Homebrew
            commonPaths = [
                "/opt/homebrew/bin/brew",
                "/usr/local/bin/brew",
                "/usr/bin/brew"
            ]
        } else {
            // Percorsi comuni per i binari di Homebrew
            commonPaths = [
                "/opt/homebrew/bin/\(command)",
                "/usr/local/bin/\(command)",
                "/usr/bin/\(command)"
            ]
        }
        
        // Verifica se esiste in uno dei percorsi comuni
        for path in commonPaths {
            if FileManager.default.fileExists(atPath: path) {
                return true
            }
        }
        
        // Se non trovato nei percorsi comuni, usa `which` con PATH completo
        return await withCheckedContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
            process.arguments = [command]
            
            // Imposta il PATH completo per includere Homebrew
            var env = ProcessInfo.processInfo.environment
            let homebrewPaths = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
            if let existingPath = env["PATH"] {
                env["PATH"] = "\(homebrewPaths):\(existingPath)"
            } else {
                env["PATH"] = homebrewPaths
            }
            process.environment = env
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = Pipe() // Ignora errori
            
            process.terminationHandler = { process in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                let found = !output.trimmingCharacters(in: .whitespaces).isEmpty
                continuation.resume(returning: found)
            }
            
            do {
                try process.run()
            } catch {
                continuation.resume(returning: false)
            }
        }
    }
    
    private func downloadWDA() {
        isDownloadingWDA = true
        wdaDownloadProgress = "Cloning WebDriverAgent repository..."
        
        Task {
            do {
                if !WDAInstaller.shared.isWDADownloaded() {
                    try await WDAInstaller.shared.downloadWDA()
                    await MainActor.run {
                        wdaDownloadProgress = "WDA downloaded successfully!"
                    }
                } else {
                    await MainActor.run {
                        wdaDownloadProgress = "WDA already downloaded"
                    }
                }
                
                await MainActor.run {
                    isDownloadingWDA = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                    isDownloadingWDA = false
                }
            }
        }
    }
    
    private func handleNextStep() {
        if currentStep == 0 {
            guard let status = dependenciesStatus, status.allInstalled else {
                errorMessage = "Please install all required dependencies before proceeding."
                showError = true
                return
            }
        } else if currentStep == 1 {
            // Verifica che WDA sia stato scaricato (opzionale, l'utente può saltare)
            // Non bloccare se non è stato scaricato, ma avvisare
            if !WDAInstaller.shared.isWDADownloaded() && wdaDownloadProgress.isEmpty {
                errorMessage = "WebDriverAgent has not been downloaded. It's recommended to download it now, but you can skip this step."
                showError = true
                return
            }
        } else if currentStep == 2 {
            guard !config.teamID.isEmpty else {
                errorMessage = "Please enter your Team ID."
                showError = true
                return
            }
        }
        
        currentStep += 1
    }
    
    private func saveConfiguration() {
        config.isFirstLaunch = false
        do {
            try ConfigManager.shared.saveConfiguration(config)
            isFirstLaunch = false
        } catch {
            errorMessage = "Failed to save configuration: \(error.localizedDescription)"
            showError = true
        }
    }
}

// MARK: - Supporting Views

struct DependencyRow: View {
    let name: String
    let isInstalled: Bool
    
    var body: some View {
        HStack {
            Image(systemName: isInstalled ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(isInstalled ? .green : .red)
            
            Text(name)
                .font(.body)
            
            Spacer()
            
            Text(isInstalled ? "Installed" : "Not Installed")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct DependenciesStatus {
    let homebrew: Bool
    let libimobiledevice: Bool
    let ideviceinstaller: Bool
    let iosDeploy: Bool
    
    var allInstalled: Bool {
        homebrew && libimobiledevice && ideviceinstaller && iosDeploy
    }
}

