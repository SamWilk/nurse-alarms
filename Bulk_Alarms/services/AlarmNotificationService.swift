//
//  AlarmNotificationService.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 6/29/26.
//

import Foundation
import UserNotifications

enum AlarmNotificationService {

    static func requestPermissions(completion: (() -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, error in
            if let error {
                print("Notification permission error: \(error.localizedDescription)")
            }

            DispatchQueue.main.async {
                completion?()
            }
        }
    }

    static func loadStatus(completion: @escaping (AlarmNotificationStatus) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let status = AlarmNotificationStatus(
                authorizationStatus: settings.authorizationStatus,
                alertSetting: settings.alertSetting,
                soundSetting: settings.soundSetting
            )

            DispatchQueue.main.async {
                completion(status)
            }
        }
    }

    static func scheduleTestNotification(after seconds: TimeInterval = 10, completion: @escaping (Result<Void, Error>) -> Void) {
        let content = UNMutableNotificationContent()
        content.title = "Nurse Alarms"
        content.body = "Test alarm notification"
        content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: "alarm-sound.caf"))

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(
            identifier: "nurse-alarm-test-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            DispatchQueue.main.async {
                if let error {
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
        }
    }

    static func schedule(for alarms: [Alarm]) {
        schedule(notificationRequests(for: alarms))
    }

    static func cancel(for alarms: [Alarm]) {
        let identifiers = alarms.flatMap { alarm in
            alarm.alarmTimes.map { identifier(for: alarm, time: $0) }
        }

        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    static func cancelAll() {
        cancelAll { }
    }

    static func reschedule(for alarms: [Alarm]) {
        let requests = notificationRequests(for: alarms)

        cancelAll {
            schedule(requests)
        }
    }

    static func reschedule(for alarm: Alarm) {
        let requests = notificationRequests(for: [alarm])
        let identifiers = alarm.alarmTimes.map { identifier(for: alarm, time: $0) }

        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
        schedule(requests)
    }

    static func identifier(for alarm: Alarm, time: AlarmTime) -> String {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time.time)

        return "nurse-alarm-\(alarm.year)-\(alarm.month)-\(alarm.day)-\(components.hour ?? 0)-\(components.minute ?? 0)"
    }

    private static func schedule(_ requests: [AlarmNotificationRequest]) {
        let center = UNUserNotificationCenter.current()

        for request in requests {
            let content = UNMutableNotificationContent()
            content.title = "Nurse Alarms"
            content.body = "Alarm for \(formattedTime(from: request.time))"
            content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: "alarm-sound.caf"))

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: request.triggerDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let notificationRequest = UNNotificationRequest(
                identifier: request.identifier,
                content: content,
                trigger: trigger
            )

            center.add(notificationRequest) { error in
                if let error {
                    print("Failed to schedule alarm notification: \(error.localizedDescription)")
                }
            }
        }
    }

    private static func cancelAll(completion: @escaping () -> Void) {
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let identifiers = requests
                .map(\.identifier)
                .filter { $0.hasPrefix("nurse-alarm-") || $0.hasPrefix("bulk-alarm-") }

            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
            completion()
        }
    }

    private static func notificationRequests(for alarms: [Alarm]) -> [AlarmNotificationRequest] {
        alarms.flatMap { alarm in
            alarm.alarmTimes.compactMap { time in
                guard alarm.isOn,
                      time.isOn,
                      let triggerDate = notificationDate(for: alarm, time: time),
                      triggerDate > .now else {
                    return nil
                }

                return AlarmNotificationRequest(
                    identifier: identifier(for: alarm, time: time),
                    triggerDate: triggerDate,
                    time: time.time
                )
            }
        }
    }

    private static func notificationDate(for alarm: Alarm, time: AlarmTime) -> Date? {
        let timeComponents = Calendar.current.dateComponents([.hour, .minute], from: time.time)

        return Calendar.current.date(from: DateComponents(
            year: alarm.year,
            month: alarm.month,
            day: alarm.day,
            hour: timeComponents.hour,
            minute: timeComponents.minute
        ))
    }

    private static func formattedTime(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

private struct AlarmNotificationRequest {
    let identifier: String
    let triggerDate: Date
    let time: Date
}

struct AlarmNotificationStatus {
    let authorizationStatus: UNAuthorizationStatus
    let alertSetting: UNNotificationSetting
    let soundSetting: UNNotificationSetting

    var title: String {
        switch authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return "Notifications On"
        case .denied:
            return "Notifications Off"
        case .notDetermined:
            return "Permission Needed"
        @unknown default:
            return "Notification Status Unknown"
        }
    }

    var detail: String {
        switch authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            if soundSetting != .enabled {
                return "Notification permission is on, but notification sounds are disabled."
            }

            return "Notifications and sounds are enabled."
        case .denied:
            return "Turn notifications on in iOS Settings so alarms can be heard."
        case .notDetermined:
            return "Allow notifications so Nurse Alarms can alert you."
        @unknown default:
            return "Check iOS Settings before relying on alarms."
        }
    }

    var iconName: String {
        switch authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return soundSetting == .enabled ? "bell.badge.fill" : "bell.slash.fill"
        case .denied:
            return "bell.slash.fill"
        case .notDetermined:
            return "bell.badge"
        @unknown default:
            return "questionmark.circle"
        }
    }

    var isAuthorized: Bool {
        switch authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied, .notDetermined:
            return false
        @unknown default:
            return false
        }
    }
}
