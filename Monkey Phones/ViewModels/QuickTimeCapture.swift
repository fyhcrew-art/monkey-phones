//
//  QuickTimeCapture.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import Foundation
import AVFoundation
import CoreMediaIO
import Combine

@MainActor
class QuickTimeCapture: ObservableObject {
    @Published var isCapturing = false
    @Published var errorMessage: String?
    
    private var captureSessions: [String: AVCaptureSession] = [:] // [udid: session]
    private var videoOutputs: [String: AVCaptureVideoDataOutput] = [:]
    private let configManager = ConfigManager.shared
    
    init() {
        enableScreenCaptureDevices()
    }
    
    // MARK: - Screen Capture Setup
    
    private func enableScreenCaptureDevices() {
        var property = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyAllowScreenCaptureDevices),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
        
        var allow: UInt32 = 1
        let size = MemoryLayout<UInt32>.size
        
        let error = CMIOObjectSetPropertyData(
            CMIOObjectID(kCMIOObjectSystemObject),
            &property,
            0,
            nil,
            UInt32(size),
            &allow
        )
        
        if error != kCMIOHardwareNoError {
            print("Failed to enable screen capture devices: \(error)")
        }
    }
    
    // MARK: - Capture Management
    
    func startCapture(for device: Device) async throws {
        guard captureSessions[device.udid] == nil else {
            return // Già in cattura
        }
        
        let session = AVCaptureSession()
        session.sessionPreset = .high
        
        // Trova il dispositivo di input per questo dispositivo iOS
        let inputDevice = try await findInputDevice(for: device)
        
        let input = try AVCaptureDeviceInput(device: inputDevice)
        
        guard session.canAddInput(input) else {
            throw CaptureError.cannotAddInput
        }
        session.addInput(input)
        
        let videoOutput = AVCaptureVideoDataOutput()
        // Il delegate verrà impostato quando necessario per il processing
        // Per ora, usiamo solo la preview layer
        videoOutput.setSampleBufferDelegate(nil, queue: DispatchQueue(label: "com.monkeyphones.capture.\(device.udid)"))
        
        guard session.canAddOutput(videoOutput) else {
            throw CaptureError.cannotAddOutput
        }
        session.addOutput(videoOutput)
        
        captureSessions[device.udid] = session
        videoOutputs[device.udid] = videoOutput
        
        let config = configManager.loadConfiguration()
        configureSession(session, with: config)
        
        session.startRunning()
        isCapturing = true
    }
    
    func stopCapture(for device: Device) {
        guard let session = captureSessions[device.udid] else {
            return
        }
        
        session.stopRunning()
        captureSessions.removeValue(forKey: device.udid)
        videoOutputs.removeValue(forKey: device.udid)
        
        if captureSessions.isEmpty {
            isCapturing = false
        }
    }
    
    func getPreviewLayer(for device: Device) -> AVCaptureVideoPreviewLayer? {
        guard let session = captureSessions[device.udid] else {
            return nil
        }
        
        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        return previewLayer
    }
    
    // MARK: - Device Discovery
    
    private func findInputDevice(for device: Device) async throws -> AVCaptureDevice {
        let discoverySession = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.external],
            mediaType: .video,
            position: .unspecified
        )
        
        // Cerca tra i dispositivi esterni (iOS devices via QuickTime)
        let devices = discoverySession.devices
        
        // Per ora, prendiamo il primo dispositivo disponibile
        // In futuro, potremmo matchare per nome/UDID se disponibile nelle proprietà
        guard let inputDevice = devices.first else {
            throw CaptureError.deviceNotFound
        }
        
        return inputDevice
    }
    
    // MARK: - Configuration
    
    private func configureSession(_ session: AVCaptureSession, with config: AppConfiguration) {
        // Configura la qualità video in base alle impostazioni
        switch config.videoQuality {
        case .p480:
            if session.canSetSessionPreset(.medium) {
                session.sessionPreset = .medium
            }
        case .p720:
            if session.canSetSessionPreset(.high) {
                session.sessionPreset = .high
            }
        case .p1080:
            if session.canSetSessionPreset(.hd1920x1080) {
                session.sessionPreset = .hd1920x1080
            }
        }
    }
}

enum CaptureError: LocalizedError {
    case deviceNotFound
    case cannotAddInput
    case cannotAddOutput
    case sessionFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .deviceNotFound:
            return "Screen capture device not found. Make sure the device is connected and unlocked."
        case .cannotAddInput:
            return "Cannot add capture input"
        case .cannotAddOutput:
            return "Cannot add capture output"
        case .sessionFailed(let message):
            return "Capture session failed: \(message)"
        }
    }
}

