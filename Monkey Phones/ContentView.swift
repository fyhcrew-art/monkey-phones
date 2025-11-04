//
//  ContentView.swift
//  Monkey Phones
//
//  Created by Vanessa Zaccaria on 04/11/25.
//

import SwiftUI

struct ContentView: View {
    @State private var isFirstLaunch = ConfigManager.shared.loadConfiguration().isFirstLaunch
    @State private var showWizard = false
    
    var body: some View {
        Group {
            if isFirstLaunch {
                WizardView(isFirstLaunch: $isFirstLaunch) {
                    isFirstLaunch = false
                }
            } else {
                DashboardView()
            }
        }
        .onAppear {
            showWizard = isFirstLaunch
        }
    }
}

#Preview {
    ContentView()
}
