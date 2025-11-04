//
//  Monkey_PhonesApp.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import SwiftUI

@main
struct Monkey_PhonesApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.titleBar)
        .windowResizability(.contentSize)
        
        Settings {
            SettingsView()
        }
    }
}
