//
//  AlarmSheet.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//

import SwiftUI

struct AlarmSheet: View {

    @Bindable var currentAlarm: Alarm

    private var date: Date? { currentAlarm.date }

    private var sortedTimeIndexes: [Int] {
        var seenTimes: Set<String> = []

        return currentAlarm.alarmTimes.indices
            .sorted {
                currentAlarm.alarmTimes[$0].time < currentAlarm.alarmTimes[$1].time
            }
            .filter { index in
                let key = timeKey(for: currentAlarm.alarmTimes[index].time)

                if seenTimes.contains(key) {
                    return false
                }

                seenTimes.insert(key)
                return true
            }
    }

    private var scheduledTimeCount: Int {
        Set(currentAlarm.alarmTimes.map { timeKey(for: $0.time) }).count
    }

    private func timeKey(for time: Date) -> String {
        Alarm.timeKey(for: time)
    }

    var body: some View {
        NavigationStack{
            alarmDetailsList
                .listStyle(.insetGrouped)
                .navigationTitle("Alarm Details")
                .navigationBarTitleDisplayMode(.inline)
        }
        .onDisappear {
            AlarmNotificationService.reschedule(for: currentAlarm)
        }
    }

    private var alarmDetailsList: some View {
        List{
            dateSection
            timesSection
        }
    }

    private var dateSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.blue, in: RoundedRectangle(cornerRadius: 8))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(primaryDateText)
                            .font(.title3.weight(.semibold))

                        Text(secondaryDateText)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Text("\(scheduledTimeCount) scheduled \(scheduledTimeCount == 1 ? "time" : "times")")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        }
    }

    private var timesSection: some View {
        Section {
            ForEach(sortedTimeIndexes, id: \.self) { index in
                AlarmTimeToggleRow(time: $currentAlarm.alarmTimes[index])
            }
        } header: {
            Text("Times")
        }
    }

    private var primaryDateText: String {
        guard let date else {
            return "\(currentAlarm.month)/\(currentAlarm.day)/\(currentAlarm.year)"
        }

        return date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }

    private var secondaryDateText: String {
        guard let date else {
            return "Year \(currentAlarm.year)"
        }

        return date.formatted(.dateTime.year())
    }
}

struct AlarmTimeToggleRow: View {

    @Binding var time: AlarmTime

    var body: some View {
        Toggle(isOn: $time.isOn) {
            HStack(spacing: 12) {
                Image(systemName: time.isOn ? "alarm.fill" : "alarm")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(time.isOn ? Color.orange : Color.gray, in: RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 3) {
                    Text(extractShortTimeFromDate(dateToString: time.time))
                        .font(.headline)

                    Text(time.isOn ? "Enabled" : "Disabled")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
        .toggleStyle(.switch)
    }
}
