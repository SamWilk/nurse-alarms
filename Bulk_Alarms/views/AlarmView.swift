//
//  AlarmView.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//

import SwiftUI
import SwiftData

struct AlarmView: View {
    
    @Environment(\.modelContext) var modelContext
    
    @Query var alarmTimesArray: [AlarmTime]
    @Query var dateSelectedArray: [DateSelected]
    @Query var savedAlarms: [Alarm]
    
    @State private var alarms: [Alarm] = []
    @State private var selectedAlarm: Alarm?
    
    private var sortedAlarms: [Alarm] {
        savedAlarms.sorted { first, second in
            alarmDate(for: first) < alarmDate(for: second)
        }
    }
    
    var body: some View {
        List{
            if !savedAlarms.isEmpty {
                Section {
                    ForEach(sortedAlarms) { alarm in
                        AlarmDateCard(alarm: alarm)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedAlarm = alarm
                            }
                    }
                    .onDelete { indexSet in
                        let alarmsToDelete = indexSet.map { sortedAlarms[$0] }
                        
                        for alarm in alarmsToDelete {
                            deleteAlarm(alarm)
                        }
                    }
                } header: {
                    HStack {
                        Text("Created Alarms")
                        Spacer()
                        Text("\(savedAlarms.count)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("\(savedAlarms.count) created alarms")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(savedAlarms.isEmpty ? "Create Alarms" : "Alarms")
        .sheet(item: $selectedAlarm) { alarm in
            AlarmSheet(currentAlarm: alarm)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .toolbar{
            if !savedAlarms.isEmpty {
                ToolbarItemGroup(placement: .topBarLeading){
                    Button(role: .destructive) {
                        deleteAllAlarms()
                    } label: {
                        Text("Delete All")
                    }
                }
            }
        }
        .overlay{
            if savedAlarms.isEmpty {
                ContentUnavailableView(label: {
                    Label("No Alarms", systemImage: "alarm")
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.black, .blue, .gray)
                }, description: {
                    Text("Generate some alarms to see them here")
                    Button("Press here to create alarms"){
                        alarms = createAlarmObjects()
                        saveAlarmObjects(alarmsToSave: alarms)
                    }
                })
            }
        }
    }
    
    func createAlarmObjects() -> [Alarm] {
        
        var newAlarms: [Alarm] = []
        let uniqueTimes = distinctAlarmTimes()
        
        for date in dateSelectedArray {
            let newAlarmObj = Alarm(AlarmTime: [],
                                       DateSelected: DateSelected(Month: date.Month, Year: date.Year, Day: date.Day))
            
            for time in uniqueTimes {
                let newTime: AlarmTime = AlarmTime(time: time.time)
                newAlarmObj.AlarmTime.append(newTime)
            }
            newAlarms.append(newAlarmObj)
        }
        
        return newAlarms
    }
    
    private func distinctAlarmTimes() -> [AlarmTime] {
        var seenTimes: Set<String> = []
        
        return alarmTimesArray
            .sorted { $0.time < $1.time }
            .filter { alarmTime in
                let key = timeKey(for: alarmTime.time)
                
                if seenTimes.contains(key) {
                    return false
                }
                
                seenTimes.insert(key)
                return true
            }
    }
    
    func saveAlarmObjects(alarmsToSave: [Alarm]) -> Void {
        do {
            savedAlarms.forEach { modelContext.delete($0) }
            dateSelectedArray.forEach { modelContext.delete($0) }
            
            for alarm in alarmsToSave {
                modelContext.insert(alarm)
            }
            
            try modelContext.save()
            rescheduleNotifications(for: alarmsToSave)
        } catch {
            print("Failed to save alarms: \(error.localizedDescription)")
        }
    }
    
    private func deleteAllAlarms() {
        cancelNotifications(for: savedAlarms)
        savedAlarms.forEach { modelContext.delete($0) }
        
        do {
            try modelContext.save()
        } catch {
            print("Failed to delete alarms: \(error.localizedDescription)")
        }
    }
    
    private func deleteAlarm(_ alarm: Alarm) {
        if selectedAlarm?.persistentModelID == alarm.persistentModelID {
            selectedAlarm = nil
        }
        
        cancelNotifications(for: [alarm])
        modelContext.delete(alarm)
        
        do {
            try modelContext.save()
        } catch {
            print("Failed to delete alarm: \(error.localizedDescription)")
        }
    }
    
    private func alarmDate(for alarm: Alarm) -> Date {
        Calendar.current.date(from: DateComponents(
            year: alarm.DateSelected.Year,
            month: alarm.DateSelected.Month,
            day: alarm.DateSelected.Day
        )) ?? .distantFuture
    }
    
    private func timeKey(for time: Date) -> String {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        return "\(components.hour ?? 0):\(components.minute ?? 0)"
    }
}

struct AlarmDateCard: View {
    
    var alarm: Alarm
    
    private var date: Date? {
        Calendar.current.date(from: DateComponents(
            year: alarm.DateSelected.Year,
            month: alarm.DateSelected.Month,
            day: alarm.DateSelected.Day
        ))
    }
    
    private var sortedTimes: [AlarmTime] {
        var seenTimes: Set<String> = []
        
        return alarm.AlarmTime
            .sorted { $0.time < $1.time }
            .filter { alarmTime in
                let key = timeKey(for: alarmTime.time)
                
                if seenTimes.contains(key) {
                    return false
                }
                
                seenTimes.insert(key)
                return true
            }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "calendar.badge.clock")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(Color.blue, in: RoundedRectangle(cornerRadius: 8))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(primaryDateText)
                    .font(.headline)
                
                Text(timeSummaryText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
    
    private var primaryDateText: String {
        guard let date else {
            return "\(alarm.DateSelected.Month)/\(alarm.DateSelected.Day)/\(alarm.DateSelected.Year)"
        }
        
        return date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }
    
    private var timeSummaryText: String {
        guard let firstTime = sortedTimes.first else {
            return "No times"
        }
        
        if sortedTimes.count == 1 {
            return extractShortTimeFromDate(dateToString: firstTime.time)
        }
        
        return "\(sortedTimes.count) times starting at \(extractShortTimeFromDate(dateToString: firstTime.time))"
    }
    
    private func timeKey(for time: Date) -> String {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        return "\(components.hour ?? 0):\(components.minute ?? 0)"
    }
}
