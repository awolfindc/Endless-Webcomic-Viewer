//
//  Wolf_s_JourneyApp.swift
//  Endless Webcomic Viewer
//
//  Created by Kevin Robinson on 2026-03-06.
//

import SwiftUI

@main
struct WolfsJourneyApp: App {
    @State private var isActive = false
    
    var body: some Scene {
        WindowGroup {
            if isActive {
                ContentView()
            } else {
                // This is your interactive Splash Screen
                ZStack {
                    Color.black.ignoresSafeArea()
                    
                    VStack(spacing: 20) {
                        Image("LaunchLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 200)
                        
                        ProgressView()
                            .tint(.white)
                    }
                }
                .onAppear {
                    // Simulates a 2-second delay for the branding to "sink in"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        withAnimation {
                            self.isActive = true
                        }
                    }
                }
            }
        }
    }
}
