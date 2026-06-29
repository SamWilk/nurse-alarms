//
//  AlarmTimeView.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//


import SwiftUI
import SwiftData

private enum AlarmTimeSheetMode: Identifiable {
    case add
    case edit(Date)
    
    var id: String {
        switch self {
        case .add:
            return "add"
        case .edit(let time):
            return "edit-\(time.timeIntervalSinceReferenceDate)"
        }
    }
}

struct AlarmTimeView: View {
    @Environment(\.modelContext) private var modelContext
    
    @Query(sort: [SortDescriptor(\AlarmTime.time)]) var alarms: [AlarmTime]
    @Query var createdAlarms: [Alarm]
    
    var distinctTimes: [Date] {
        var seenTimes: Set<String> = []
        
        return alarms
            .map { $0.time }
            .sorted()
            .filter { time in
                let key = timeKey(for: time)
                
                if seenTimes.contains(key) {
                    return false
                }
                
                seenTimes.insert(key)
                return true
            }
    }
    
    @State private var activeSheet: AlarmTimeSheetMode?
    @State private var value: Date = Date()
    
    var body: some View {
        List {
            Section {
                ForEach(distinctTimes, id: \.self){ time in
                    AlarmTimeCell(time: time)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            activeSheet = .edit(time)
                        }
                }
                .onDelete{ indexSet in
                    let timesToDelete = indexSet.map { distinctTimes[$0] }
                    
                    for time in timesToDelete {
                        deleteAlarmTime(time)
                    }
                }
            } header: {
                HStack {
                    Text("Alarm Times")
                    Spacer()
                    Text("\(distinctTimes.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("\(distinctTimes.count) alarm times")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(distinctTimes.isEmpty ? "Create Alarm Times" : "Alarm Times")
        .sheet(item: $activeSheet) { sheet in
            TimeEditorSheet(activeSheet: $activeSheet, timeToSave: $value, mode: sheet)
                .presentationDetents([.height(360)])
                .presentationDragIndicator(.visible)
        }
        .toolbar{
            if !distinctTimes.isEmpty{
                ToolbarItemGroup(placement: .topBarTrailing){
                    Button{
                        activeSheet = .add
                    } label: {
                        Image(systemName: "plus")
                    }
                }
                
                ToolbarItemGroup(placement: .topBarLeading){
                    Button(role: .destructive) {
                        deleteAllAlarmTimes()
                    } label: {
                        Text("Delete All")
                    }
                }
            }
        }
        .overlay{
            if distinctTimes.isEmpty {
                ContentUnavailableView(label: {
                    Label("No Alarm Times",
                          systemImage: "clock.arrow.circlepath")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.black, .blue, .gray)
                }, description: {
                    Text("Start adding alarm times to see your list")
                }, actions: {
                    Button { activeSheet = .add } label: {
                        Text("Add Alarm Time")
                            .frame(width: 140, height: 35)
                    }
                })
            }
        }
    }
    
    private func deleteAlarmTime(_ time: Date) {
        cancelAllBulkAlarmNotifications()
        removeCreatedAlarmTimes(matching: time)
        
        alarms
            .filter { timesMatch($0.time, time) }
            .forEach { modelContext.delete($0) }
        
        do {
            try modelContext.save()
            scheduleNotifications(for: createdAlarms.filter { !$0.AlarmTime.isEmpty })
        } catch {
            print("Failed to delete alarm time: \(error.localizedDescription)")
        }
    }
    
    private func deleteAllAlarmTimes() {
        cancelAllBulkAlarmNotifications()
        createdAlarms.forEach { modelContext.delete($0) }
        alarms.forEach { modelContext.delete($0) }
        
        do {
            try modelContext.save()
        } catch {
            print("Failed to delete alarm times: \(error.localizedDescription)")
        }
    }
    
    private func removeCreatedAlarmTimes(matching time: Date) {
        for alarm in createdAlarms {
            alarm.AlarmTime.removeAll { timesMatch($0.time, time) }
            
            if alarm.AlarmTime.isEmpty {
                modelContext.delete(alarm)
            }
        }
    }
    
    private func timesMatch(_ first: Date, _ second: Date) -> Bool {
        let firstComponents = Calendar.current.dateComponents([.hour, .minute], from: first)
        let secondComponents = Calendar.current.dateComponents([.hour, .minute], from: second)
        
        return firstComponents.hour == secondComponents.hour
        && firstComponents.minute == secondComponents.minute
    }
    
    private func timeKey(for time: Date) -> String {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        return "\(components.hour ?? 0):\(components.minute ?? 0)"
    }
}

struct AlarmTimeCell: View {
    
    var time: Date
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "alarm")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Color.orange, in: RoundedRectangle(cornerRadius: 8))
            
            VStack(alignment: .leading, spacing: 3) {
                Text(extractShortTimeFromDate(dateToString: time))
                    .font(.title3.weight(.semibold))
                
                Text(time.formatted(.dateTime.hour().minute().timeZone()))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "pencil")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

private struct TimeEditorSheet: View {
    
    @Environment(\.modelContext) private var modelContext
    
    @Query(sort: [SortDescriptor(\AlarmTime.time)]) var alarms: [AlarmTime]
    @Query var createdAlarms: [Alarm]
    
    @Binding var activeSheet: AlarmTimeSheetMode?
    @Binding var timeToSave: Date
    var mode: AlarmTimeSheetMode
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                VStack(spacing: 6) {
                    Text(extractShortTimeFromDate(dateToString: timeToSave))
                        .font(.system(size: 46, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 18)
                
                DatePicker("Alarm Time", selection: $timeToSave, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxHeight: 150)
                    .clipped()
                
                Button {
                    saveTime()
                } label: {
                    Label(buttonTitle, systemImage: buttonSystemImage)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal)
                
                Spacer(minLength: 0)
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        activeSheet = nil
                    }
                }
            }
            .onAppear {
                switch mode {
                case .add:
                    timeToSave = .now
                case .edit(let time):
                    timeToSave = time
                }
            }
        }
    }
    
    private func saveTime() {
        if case .edit = mode {
            cancelAllBulkAlarmNotifications()
        }
        
        switch mode {
        case .add:
            modelContext.insert(AlarmTime(time: normalizedTime))
        case .edit(let originalTime):
            updateAlarmTimes(from: originalTime, to: normalizedTime)
        }
        
        do {
            try modelContext.save()
            
            if case .edit = mode {
                scheduleNotifications(for: createdAlarms)
            }
            
            activeSheet = nil
        } catch {
            print("Failed to save alarm time: \(error.localizedDescription)")
        }
    }
    
    private func updateAlarmTimes(from originalTime: Date, to newTime: Date) {
        alarms
            .filter { timesMatch($0.time, originalTime) }
            .forEach { $0.time = newTime }
        
        for alarm in createdAlarms {
            alarm.AlarmTime
                .filter { timesMatch($0.time, originalTime) }
                .forEach { $0.time = newTime }
            removeDuplicateTimes(from: alarm)
        }
    }
    
    private func removeDuplicateTimes(from alarm: Alarm) {
        var seenTimes: Set<String> = []
        
        alarm.AlarmTime.removeAll { time in
            let key = timeKey(for: time.time)
            
            if seenTimes.contains(key) {
                modelContext.delete(time)
                return true
            }
            
            seenTimes.insert(key)
            return false
        }
    }
    
    private func timeKey(for time: Date) -> String {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        return "\(components.hour ?? 0):\(components.minute ?? 0)"
    }
    
    private func timesMatch(_ first: Date, _ second: Date) -> Bool {
        let firstComponents = Calendar.current.dateComponents([.hour, .minute], from: first)
        let secondComponents = Calendar.current.dateComponents([.hour, .minute], from: second)
        
        return firstComponents.hour == secondComponents.hour
        && firstComponents.minute == secondComponents.minute
    }
    
    private var navigationTitle: String {
        switch mode {
        case .add:
            return "Add Time"
        case .edit:
            return "Edit Time"
        }
    }
    
    private var subtitle: String {
        switch mode {
        case .add:
            return "New alarm time"
        case .edit:
            return "Update alarm time"
        }
    }
    
    private var buttonTitle: String {
        switch mode {
        case .add:
            return "Add Alarm Time"
        case .edit:
            return "Save Time"
        }
    }
    
    private var buttonSystemImage: String {
        switch mode {
        case .add:
            return "plus"
        case .edit:
            return "checkmark"
        }
    }
    
    private var normalizedTime: Date {
        let components = Calendar.current.dateComponents([.hour, .minute], from: timeToSave)
        return Calendar.current.date(from: DateComponents(
            year: 2000,
            month: 1,
            day: 1,
            hour: components.hour,
            minute: components.minute
        )) ?? timeToSave
    }
}

extension Sequence where Iterator.Element: Hashable {
    
    func uniqueValues() -> [Iterator.Element] {
        var seen: Set<Iterator.Element> = []
        return filter { seen.insert($0).inserted }
    }
}
