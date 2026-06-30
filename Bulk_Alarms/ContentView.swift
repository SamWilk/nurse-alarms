//
//  ContentView.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @AppStorage("hasSeenSilenceReminder") private var hasSeenSilenceReminder = false
    @State private var isShowingOnboarding = false
    
    var body: some View {
        TabView{
            NavigationStack() {
                DatePickerView()
                    .navigationTitle("Select Dates")
            }
            .tabItem {
                Text("Set Dates")
                Image(systemName: "calendar")
            }
            .tag(0)
            
            NavigationStack() {
                AlarmTimeView()
            }
            .tabItem {
                Text("Set Alarm Times")
                Image(systemName: "clock")
            }
            .tag(1)
            
            
            NavigationStack() {
                AlarmView()
            }
            .tabItem {
                Text("Create Alarms")
                Image(systemName: "square.and.arrow.up.badge.clock.fill")
            }
            .tag(2)
            
        }
        .onAppear {
            AlarmNotificationService.requestPermissions()
            
            if !hasSeenOnboarding {
                isShowingOnboarding = true
            }
        }
        .fullScreenCover(isPresented: $isShowingOnboarding) {
            OnboardingView {
                hasSeenOnboarding = true
                hasSeenSilenceReminder = true
                isShowingOnboarding = false
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Alarm.self, AlarmTime.self, DateSelected.self], inMemory: false)
}

extension Date {
    func get(_ components: Calendar.Component..., calendar: Calendar = Calendar.current) -> DateComponents {
        return calendar.dateComponents(Set(components), from: self)
    }
    
    func get(_ component: Calendar.Component, calendar: Calendar = Calendar.current) -> Int {
        return calendar.component(component, from: self)
    }
}

func extractShortTimeFromDate(dateToString: Date) -> String {
    
    let formatter = DateFormatter()
    formatter.timeStyle = .short
    let currentTime = formatter.string(from: dateToString)
    
    return currentTime
}

func extractDateOnlyFromDate(dateToString: Date) -> String {
    
    let formatter = DateFormatter()
    formatter.dateStyle = .short
    let currentTime = formatter.string(from: dateToString)
    
    return currentTime
}

func formatAlarmDate(alarmToFormat: Alarm) -> String {

    var formattedString: String = ""
    
    // Format string with date components
    let dateString = "\(alarmToFormat.month)/\(alarmToFormat.day)/\(alarmToFormat.year) "

    formattedString += dateString

    //Return string
    return formattedString
}
