//
//  SilvaHubApp.swift
//  SilvaHub
//
//  Main app entry point
//

import SwiftUI
import FirebaseCore

// AppDelegate to handle Firebase configuration properly
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        FirebaseApp.configure()

        // Verify Firebase initialized successfully
        if FirebaseApp.app() != nil {
            print("✅ Firebase initialized successfully")
        }

        return true
    }
}

@main
struct SilvaHubApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var authViewModel = AuthViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authViewModel)
        }
    }
}
