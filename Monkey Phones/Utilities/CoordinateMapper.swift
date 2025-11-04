//
//  CoordinateMapper.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import Foundation
import SwiftUI

class CoordinateMapper {
    /// Converte le coordinate del click dalla preview alle coordinate reali del dispositivo
    static func mapPreviewToDevice(
        previewPoint: CGPoint,
        previewSize: CGSize,
        deviceSize: CGSize
    ) -> CGPoint {
        // Calcola il rapporto di scala tra preview e dispositivo
        let scaleX = deviceSize.width / previewSize.width
        let scaleY = deviceSize.height / previewSize.height
        
        // Applica il rapporto di scala alle coordinate
        let deviceX = previewPoint.x * scaleX
        let deviceY = previewPoint.y * scaleY
        
        // Assicurati che le coordinate siano dentro i bounds del dispositivo
        let clampedX = max(0, min(deviceX, deviceSize.width))
        let clampedY = max(0, min(deviceY, deviceSize.height))
        
        return CGPoint(x: clampedX, y: clampedY)
    }
    
    /// Converte le coordinate del dispositivo alle coordinate della preview
    static func mapDeviceToPreview(
        devicePoint: CGPoint,
        previewSize: CGSize,
        deviceSize: CGSize
    ) -> CGPoint {
        let scaleX = previewSize.width / deviceSize.width
        let scaleY = previewSize.height / deviceSize.height
        
        let previewX = devicePoint.x * scaleX
        let previewY = devicePoint.y * scaleY
        
        return CGPoint(x: previewX, y: previewY)
    }
}



