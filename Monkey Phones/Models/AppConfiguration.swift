//
//  AppConfiguration.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import Foundation

struct AppConfiguration: Codable {
    var isFirstLaunch: Bool
    var teamID: String
    var bundleID: String
    var wdaBasePort: Int
    var videoQuality: VideoQuality
    var videoFramerate: VideoFramerate
    var theme: AppTheme
    var autoStartWDA: Bool
    var maxDevices: Int
    
    init(isFirstLaunch: Bool = true, teamID: String = "", bundleID: String = "com.facebook.WebDriverAgentRunner", wdaBasePort: Int = 8100, videoQuality: VideoQuality = .p720, videoFramerate: VideoFramerate = .fps30, theme: AppTheme = .system, autoStartWDA: Bool = true, maxDevices: Int = 15) {
        self.isFirstLaunch = isFirstLaunch
        self.teamID = teamID
        self.bundleID = bundleID
        self.wdaBasePort = wdaBasePort
        self.videoQuality = videoQuality
        self.videoFramerate = videoFramerate
        self.theme = theme
        self.autoStartWDA = autoStartWDA
        self.maxDevices = maxDevices
    }
}

enum VideoQuality: String, Codable, CaseIterable {
    case p480 = "480p"
    case p720 = "720p"
    case p1080 = "1080p"
    
    var width: Int {
        switch self {
        case .p480: return 640
        case .p720: return 1280
        case .p1080: return 1920
        }
    }
    
    var height: Int {
        switch self {
        case .p480: return 480
        case .p720: return 720
        case .p1080: return 1080
        }
    }
}

enum VideoFramerate: String, Codable, CaseIterable {
    case fps15 = "15fps"
    case fps30 = "30fps"
    case fps60 = "60fps"
    
    var value: Int {
        switch self {
        case .fps15: return 15
        case .fps30: return 30
        case .fps60: return 60
        }
    }
}

enum AppTheme: String, Codable, CaseIterable {
    case light
    case dark
    case system
}



