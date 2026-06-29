//
//  AlarmSheet.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//

import SwiftUI

struct AlarmSheet: View {
    
    @Bindable var currentAlarm: Alarm
    
    private var date: Date? {
        Calendar.current.date(from: DateComponents(
            year: currentAlarm.DateSelected.Year,
            month: currentAlarm.DateSelected.Month,
            day: currentAlarm.DateSelected.Day
        ))
    }
    
    private var sortedTimeIndexes: [Int] {
        var seenTimes: Set<String> = []
        
        return currentAlarm.AlarmTime.indices
            .sorted {
                currentAlarm.AlarmTime[$0].time < currentAlarm.AlarmTime[$1].time
            }
            .filter { index in
                let key = timeKey(for: currentAlarm.AlarmTime[index].time)
                
                if seenTimes.contains(key) {
                    return false
                }
                
                seenTimes.insert(key)
                return true
            }
    }
    
    private var scheduledTimeCount: Int {
        Set(currentAlarm.AlarmTime.map { timeKey(for: $0.time) }).count
    }
    
    private func timeKey(for time: Date) -> String {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        return "\(components.hour ?? 0):\(components.minute ?? 0)"
    }
    
    var body: some View {
        NavigationStack{
            List{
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
                
                Section {
                    ForEach(sortedTimeIndexes, id: \.self) { index in
                        AlarmTimeToggleRow(time: $currentAlarm.AlarmTime[index])
                    }
                } header: {
                    Text("Times")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Alarm Details")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onDisappear {
            rescheduleNotifications(for: currentAlarm)
        }
    }
    
    private var primaryDateText: String {
        guard let date else {
            return "\(currentAlarm.DateSelected.Month)/\(currentAlarm.DateSelected.Day)/\(currentAlarm.DateSelected.Year)"
        }
        
        return date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }
    
    private var secondaryDateText: String {
        guard let date else {
            return "Year \(currentAlarm.DateSelected.Year)"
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
