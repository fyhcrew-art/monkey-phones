//
//  WDAInstaller.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import Foundation

class WDAInstaller {
    static let shared = WDAInstaller()
    
    private let wdaRepoURL = "https://github.com/appium/WebDriverAgent.git"
    private let wdaPath = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("WebDriverAgent")
    
    private init() {}
    
    /// Verifica se WDA è già clonato
    func isWDADownloaded() -> Bool {
        return FileManager.default.fileExists(atPath: wdaPath.path)
    }
    
    /// Clona il repository WebDriverAgent
    func downloadWDA() async throws {
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            process.arguments = ["clone", wdaRepoURL, wdaPath.path]
            process.currentDirectoryPath = FileManager.default.homeDirectoryForCurrentUser.path
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            process.terminationHandler = { process in
                if process.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    let errorData = pipe.fileHandleForReading.readDataToEndOfFile()
                    let errorString = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                    continuation.resume(throwing: WDAInstallError.cloneFailed(errorString))
                }
            }
            
            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
    
    /// Builda e firma WDA per un dispositivo specifico
    func buildAndSignWDA(teamID: String, bundleID: String, udid: String) async throws {
        let wdaProjectPath = wdaPath.appendingPathComponent("WebDriverAgent.xcodeproj")
        
        guard FileManager.default.fileExists(atPath: wdaProjectPath.path) else {
            throw WDAInstallError.projectNotFound
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            // Usa xcodebuild per buildare e firmare
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/xcodebuild")
            process.arguments = [
                "-project", wdaProjectPath.path,
                "-scheme", "WebDriverAgentRunner",
                "-destination", "id=\(udid)",
                "-configuration", "Debug",
                "DEVELOPMENT_TEAM=\(teamID)",
                "PRODUCT_BUNDLE_IDENTIFIER=\(bundleID)",
                "CODE_SIGN_IDENTITY=Apple Development",
                "CODE_SIGN_STYLE=Automatic"
            ]
            process.currentDirectoryPath = wdaPath.path
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            process.terminationHandler = { process in
                if process.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    let errorData = pipe.fileHandleForReading.readDataToEndOfFile()
                    let errorString = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                    continuation.resume(throwing: WDAInstallError.buildFailed(errorString))
                }
            }
            
            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
    
    /// Installa WDA sul dispositivo
    func installWDA(udid: String) async throws {
        // Cerca l'app in vari percorsi possibili
        var appPath: URL?
        
        // Prima cerca nel percorso standard locale
        let localPath = wdaPath
            .appendingPathComponent("DerivedData")
            .appendingPathComponent("Build")
            .appendingPathComponent("Products")
            .appendingPathComponent("Debug-iphoneos")
            .appendingPathComponent("WebDriverAgentRunner-Runner.app")
        
        if FileManager.default.fileExists(atPath: localPath.path) {
            appPath = localPath
        }
        
        // Se non trovato, cerca usando xcodebuild -showBuildSettings
        if appPath == nil {
            appPath = try await findAppPath(udid: udid)
        }
        
        // Se ancora non trovato, cerca manualmente in DerivedData
        if appPath == nil {
            appPath = findAppInDerivedData()
        }
        
        guard let finalAppPath = appPath, FileManager.default.fileExists(atPath: finalAppPath.path) else {
            // Mostra dove ha cercato per aiutare nel debug
            let searchPaths = [
                localPath.path,
                "xcodebuild -showBuildSettings output",
                "~/Library/Developer/Xcode/DerivedData"
            ]
            throw WDAInstallError.appNotFound
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/local/bin/ios-deploy")
            process.arguments = ["--id", udid, "--bundle", finalAppPath.path]
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            process.terminationHandler = { process in
                if process.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    let errorData = pipe.fileHandleForReading.readDataToEndOfFile()
                    let errorString = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                    continuation.resume(throwing: WDAInstallError.installFailed(errorString))
                }
            }
            
            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
    
    /// Verifica se WDA è installato sul dispositivo
    func isWDAInstalled(udid: String) async -> Bool {
        return await withCheckedContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/local/bin/ideviceinstaller")
            process.arguments = ["-u", udid, "-l"]
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            process.terminationHandler = { process in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                continuation.resume(returning: output.contains("WebDriverAgent"))
            }
            
            do {
                try process.run()
            } catch {
                continuation.resume(returning: false)
            }
        }
    }
    
    func getWDAPath() -> URL {
        return wdaPath
    }
    
    /// Avvia WDA sul dispositivo
    func launchWDA(udid: String, bundleID: String) async throws {
        // Prima verifica quale bundle ID è realmente installato
        let installedBundleID = try await getInstalledBundleID(udid: udid)
        let finalBundleID = installedBundleID ?? bundleID
        
        return try await withCheckedThrowingContinuation { continuation in
            // Prova prima con ideviceinstaller per ottenere il bundle ID corretto
            // Poi usa idevicedebug per avviare l'app
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/local/bin/idevicedebug")
            process.arguments = ["-u", udid, "run", finalBundleID]
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            process.terminationHandler = { process in
                if process.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    let errorData = pipe.fileHandleForReading.readDataToEndOfFile()
                    let errorString = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                    // Non lanciare errore se l'app è già in esecuzione
                    if errorString.contains("already running") || errorString.contains("already debugged") || errorString.contains("Connection refused") {
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: WDAInstallError.installFailed("Failed to launch WDA: \(errorString)\n\nTried bundle ID: \(finalBundleID)"))
                    }
                }
            }
            
            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
    
    /// Ottiene il bundle ID installato di WDA sul dispositivo
    private func getInstalledBundleID(udid: String) async throws -> String? {
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/local/bin/ideviceinstaller")
            process.arguments = ["-u", udid, "-l"]
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            process.terminationHandler = { process in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                
                // Cerca WebDriverAgent nell'output e estrai il bundle ID
                let lines = output.components(separatedBy: .newlines)
                for line in lines {
                    if line.contains("WebDriverAgent") || line.contains("webdriveragent") {
                        // Il bundle ID è tipicamente nella forma: com.bundle.id
                        // Cerca pattern come "com.*.WebDriverAgent*" o simile
                        let components = line.components(separatedBy: .whitespaces)
                        for component in components {
                            if component.hasPrefix("com.") && (component.contains("WebDriverAgent") || component.contains("webdriveragent")) {
                                continuation.resume(returning: component.trimmingCharacters(in: .whitespacesAndNewlines))
                                return
                            }
                        }
                    }
                }
                continuation.resume(returning: nil)
            }
            
            do {
                try process.run()
            } catch {
                continuation.resume(returning: nil)
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func findAppPath(udid: String) async throws -> URL? {
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/xcodebuild")
            process.arguments = [
                "-project", wdaPath.appendingPathComponent("WebDriverAgent.xcodeproj").path,
                "-scheme", "WebDriverAgentRunner",
                "-destination", "id=\(udid)",
                "-showBuildSettings",
                "-configuration", "Debug"
            ]
            process.currentDirectoryPath = wdaPath.path
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            process.terminationHandler = { [weak self] process in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                
                // Cerca BUILT_PRODUCTS_DIR nell'output
                if let productsDir = self?.extractBuildSetting(output: output, key: "BUILT_PRODUCTS_DIR") {
                    let appPath = URL(fileURLWithPath: productsDir).appendingPathComponent("WebDriverAgentRunner-Runner.app")
                    continuation.resume(returning: appPath)
                } else {
                    continuation.resume(returning: nil)
                }
            }
            
            do {
                try process.run()
            } catch {
                continuation.resume(returning: nil)
            }
        }
    }
    
    private func extractBuildSetting(output: String, key: String) -> String? {
        let lines = output.components(separatedBy: .newlines)
        for line in lines {
            if line.contains("\(key) =") {
                let parts = line.components(separatedBy: "=")
                if parts.count >= 2 {
                    return parts[1].trimmingCharacters(in: .whitespaces)
                }
            }
        }
        return nil
    }
    
    private func findAppInDerivedData() -> URL? {
        let derivedDataPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Developer/Xcode/DerivedData")
        
        guard let enumerator = FileManager.default.enumerator(
            at: derivedDataPath,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return nil
        }
        
        for case let url as URL in enumerator {
            if url.lastPathComponent == "WebDriverAgentRunner-Runner.app" {
                return url
            }
        }
        
        return nil
    }
}

enum WDAInstallError: LocalizedError {
    case cloneFailed(String)
    case projectNotFound
    case buildFailed(String)
    case appNotFound
    case installFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .cloneFailed(let message):
            return "Failed to clone WebDriverAgent: \(message)"
        case .projectNotFound:
            return "WebDriverAgent project not found. Make sure WDA is downloaded."
        case .buildFailed(let message):
            return "Failed to build WebDriverAgent: \(message)\n\nMake sure:\n- Your Team ID is correct\n- You have a valid Apple Developer certificate\n- The device is connected and unlocked"
        case .appNotFound:
            return "WebDriverAgent app not found after build.\n\nSearched in:\n- ~/WebDriverAgent/DerivedData/Build/Products/Debug-iphoneos/\n- ~/Library/Developer/Xcode/DerivedData/\n\nTry building manually with Xcode to verify the build works."
        case .installFailed(let message):
            return "Failed to install WebDriverAgent: \(message)\n\nMake sure:\n- The device is connected via USB\n- The device is unlocked\n- You trust the computer on the device"
        }
    }
}

