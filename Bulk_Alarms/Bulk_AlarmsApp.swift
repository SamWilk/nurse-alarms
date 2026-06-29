//
//  Bulk_AlarmsApp.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//

import SwiftUI
import SwiftData
import UIKit
import UserNotifications

@main
struct Bulk_AlarmsApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            DateSelected.self,
            AlarmTime.self,
            Alarm.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            AppStartView()
        }
        .modelContainer(sharedModelContainer)
    }
}

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

struct AppStartView: View {
    
    @State private var isShowingLoadingScreen = true
    
    var body: some View {
        Group {
            if isShowingLoadingScreen {
                LoadingView()
            } else {
                ContentView()
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(1.5))
            
            withAnimation(.easeInOut(duration: 0.25)) {
                isShowingLoadingScreen = false
            }
        }
    }
}

struct LoadingView: View {
    
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            
            Text("Nurse Alarms")
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
        }
    }
}
