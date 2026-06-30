//
//  Alarm.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//


import SwiftData
import SwiftUI

@Model
final class Alarm{
    
    var AlarmID = UUID()
    var AlarmTime: [AlarmTime]
    var DateSelected: DateSelected?
    var Month: Int = 1
    var Year: Int = 2026
    var Day: Int = 1
    var HasRun: Bool = false
    var IsOn: Bool = true
    
    init(AlarmTime: [AlarmTime], DateSelected: DateSelected) {
        self.AlarmTime = AlarmTime
        self.DateSelected = nil
        self.Month = DateSelected.Month
        self.Year = DateSelected.Year
        self.Day = DateSelected.Day
    }

    init(AlarmTime: [AlarmTime], month: Int, year: Int, day: Int) {
        self.AlarmTime = AlarmTime
        self.DateSelected = nil
        self.Month = month
        self.Year = year
        self.Day = day
    }

    var alarmTimes: [AlarmTime] {
        get { AlarmTime }
        set { AlarmTime = newValue }
    }

    var month: Int {
        get { Month }
        set { Month = newValue }
    }

    var year: Int {
        get { Year }
        set { Year = newValue }
    }

    var day: Int {
        get { Day }
        set { Day = newValue }
    }

    var isOn: Bool {
        get { IsOn }
        set { IsOn = newValue }
    }

    var date: Date? {
        Calendar.current.date(from: DateComponents(
            year: year,
            month: month,
            day: day
        ))
    }

    var sortedUniqueTimes: [AlarmTime] {
        var seenTimes: Set<String> = []

        return alarmTimes
            .sorted { $0.time < $1.time }
            .filter { alarmTime in
                let key = Self.timeKey(for: alarmTime.time)

                if seenTimes.contains(key) {
                    return false
                }

                seenTimes.insert(key)
                return true
            }
    }

    func matches(month: Int, day: Int, year: Int) -> Bool {
        self.month == month && self.day == day && self.year == year
    }

    func containsTime(matching time: Date) -> Bool {
        alarmTimes.contains {
            Self.timesMatch($0.time, time)
        }
    }

    static func timesMatch(_ first: Date, _ second: Date) -> Bool {
        timeKey(for: first) == timeKey(for: second)
    }

    static func timeKey(for time: Date) -> String {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        return "\(components.hour ?? 0):\(components.minute ?? 0)"
    }
}
