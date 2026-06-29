//
//  ContentView.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//

import SwiftUI
import SwiftData
import UserNotifications

struct ContentView: View {
    
    @AppStorage("hasSeenSilenceReminder") private var hasSeenSilenceReminder = false
    @State private var isShowingSilenceReminder = false
    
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
                Text("Create Alerts")
                Image(systemName: "square.and.arrow.up.badge.clock.fill")
            }
            .tag(2)
            
        }
        .onAppear {
            requestNotificationPermissions()
            
            if !hasSeenSilenceReminder {
                isShowingSilenceReminder = true
            }
        }
        .alert("Before Bed", isPresented: $isShowingSilenceReminder) {
            Button("Got It") {
                hasSeenSilenceReminder = true
            }
        } message: {
            Text("Make sure your phone is not silenced before going to bed so your alarm can be heard.")
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Alarm.self, AlarmTime.self, DateSelected.self], inMemory: false)
}

private func requestNotificationPermissions() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .timeSensitive]) { granted, error in
            if let error = error {
                print("Notification permission error: \(error.localizedDescription)")
            }
        }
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
    let dateString = "\(alarmToFormat.DateSelected.Month)/\(alarmToFormat.DateSelected.Day)/\(alarmToFormat.DateSelected.Year) "

    formattedString += dateString

    //Return string
    return formattedString
}

func scheduleNotifications(for alarms: [Alarm]) {
    let center = UNUserNotificationCenter.current()
    
    for alarm in alarms where alarm.IsOn {
        for time in alarm.AlarmTime where time.isOn {
            guard let triggerDate = notificationDate(for: alarm, time: time),
                  triggerDate > .now else {
                continue
            }
            
            let content = UNMutableNotificationContent()
            content.title = "Nurse Alarms"
            content.body = "Alarm for \(extractShortTimeFromDate(dateToString: time.time))"
            content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: "alarm-sound.caf"))
            content.interruptionLevel = .timeSensitive
            
            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: triggerDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: notificationIdentifier(for: alarm, time: time),
                content: content,
                trigger: trigger
            )
            
            center.add(request) { error in
                if let error {
                    print("Failed to schedule alarm notification: \(error.localizedDescription)")
                }
            }
        }
    }
}

func cancelNotifications(for alarms: [Alarm]) {
    let identifiers = alarms.flatMap { alarm in
        alarm.AlarmTime.map { notificationIdentifier(for: alarm, time: $0) }
    }
    
    UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
}

func cancelAllBulkAlarmNotifications() {
    UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
        let identifiers = requests
            .map(\.identifier)
            .filter { $0.hasPrefix("nurse-alarm-") || $0.hasPrefix("bulk-alarm-") }
        
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}

func rescheduleNotifications(for alarms: [Alarm]) {
    cancelAllBulkAlarmNotifications()
    scheduleNotifications(for: alarms)
}

func rescheduleNotifications(for alarm: Alarm) {
    cancelNotifications(for: [alarm])
    scheduleNotifications(for: [alarm])
}

func notificationIdentifier(for alarm: Alarm, time: AlarmTime) -> String {
    let date = alarm.DateSelected
    let components = Calendar.current.dateComponents([.hour, .minute], from: time.time)
    
    return "nurse-alarm-\(date.Year)-\(date.Month)-\(date.Day)-\(components.hour ?? 0)-\(components.minute ?? 0)"
}

private func notificationDate(for alarm: Alarm, time: AlarmTime) -> Date? {
    let timeComponents = Calendar.current.dateComponents([.hour, .minute], from: time.time)
    
    return Calendar.current.date(from: DateComponents(
        year: alarm.DateSelected.Year,
        month: alarm.DateSelected.Month,
        day: alarm.DateSelected.Day,
        hour: timeComponents.hour,
        minute: timeComponents.minute
    ))
}
