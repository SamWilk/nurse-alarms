//
//  DatePickerView.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//

import SwiftUI
import SwiftData

struct DatePickerView: View {
    
    @Environment(\.modelContext) var context
    @Environment(\.calendar) var calendar
    @Environment(\.timeZone) var timeZone
    
    @State private var dates: Set<DateComponents> = []
    
    @Query(sort: [
        SortDescriptor(\DateSelected.Year),
        SortDescriptor(\DateSelected.Month),
        SortDescriptor(\DateSelected.Day)
    ]) var datesPicked: [DateSelected]
    @Query var createdAlarms: [Alarm]
    
    var today: DateComponents = Date().get(.day, .month, .year)
    
    var bounds: Range<Date> {
        let start = calendar.date(from: DateComponents(
            timeZone: timeZone,
            year: today.year,
            month: today.month,
            day: today.day))!
        let end = calendar.date(from: DateComponents(
            timeZone: timeZone,
            year: (today.year ?? 2024) + 1000,
            month: 12,
            day: 31))!
        return start ..< end
    }
    
    var body: some View {
        VStack{
            NavigationStack{
                Form{
                    MultiDatePicker("Dates Available", selection: $dates, in: bounds)
                }.datePickerStyle(.graphical)
                    .toolbar{
                        ToolbarItemGroup(placement: .topBarTrailing){
                            SaveDatesView(dates: dates)
                        }
                        
                        ToolbarItemGroup(placement: .topBarLeading){
                            Button("Delete"){
                                deleteAllDates()
                            }
                        }
                        
                        ToolbarItemGroup(placement: .topBarLeading){
                            Button("Unselect"){
                                dates = []
                            }
                        }
                    }
                List{
                    Section {
                        ForEach(datesPicked){ day in
                            DaySelectedCell(item: day)
                        }
                        .onDelete{ indexSet in
                            let datesToDelete = indexSet.map { datesPicked[$0] }
                            
                            for date in datesToDelete {
                                deleteDate(date)
                            }
                        }
                    } header: {
                        HStack {
                            Text("Selected Dates")
                            Spacer()
                            Text("\(datesPicked.count)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .accessibilityLabel("\(datesPicked.count) selected dates")
                        }
                    }
                }
                .frame(height: 250)
                .listStyle(.insetGrouped)
                .overlay {
                    if datesPicked.isEmpty {
                        ContentUnavailableView(label: {
                            Label("No Dates", systemImage: "calendar.badge.plus")
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.black, .blue, .gray)
                        }, description: {
                            Text("Add dates from the calendar to view list")
                        })
                    }
                }
                
            }
        }
    }
    
    private func deleteAllDates() {
        let alarmsToDelete = alarms(for: datesPicked) + alarms(for: dates)
        AlarmNotificationService.cancel(for: alarmsToDelete)
        deleteAlarms(for: datesPicked)
        deleteAlarms(for: dates)
        datesPicked.forEach { context.delete($0) }
        
        do {
            try context.save()
            dates.removeAll()
        } catch {
            print("Failed to delete selected dates: \(error.localizedDescription)")
        }
    }
    
    private func deleteDate(_ date: DateSelected) {
        removeDateFromCalendarSelection(date)
        AlarmNotificationService.cancel(for: alarms(for: date))
        deleteAlarms(for: date)
        context.delete(date)
        
        do {
            try context.save()
        } catch {
            print("Failed to delete selected date: \(error.localizedDescription)")
        }
    }
    
    private func removeDateFromCalendarSelection(_ date: DateSelected) {
        dates = dates.filter {
            !date.matches(month: $0.month ?? 0, day: $0.day ?? 0, year: $0.year ?? 0)
        }
    }
    
    private func deleteAlarms(for dates: [DateSelected]) {
        dates.forEach { deleteAlarms(for: $0) }
    }
    
    private func deleteAlarms(for dates: Set<DateComponents>) {
        dates.forEach { deleteAlarms(for: $0) }
    }
    
    private func deleteAlarms(for date: DateSelected) {
        alarms(for: date)
            .forEach { context.delete($0) }
    }
    
    private func deleteAlarms(for date: DateComponents) {
        alarms(for: date)
            .forEach { context.delete($0) }
    }
    
    private func alarms(for dates: [DateSelected]) -> [Alarm] {
        dates.flatMap { alarms(for: $0) }
    }
    
    private func alarms(for dates: Set<DateComponents>) -> [Alarm] {
        dates.flatMap { alarms(for: $0) }
    }
    
    private func alarms(for date: DateSelected) -> [Alarm] {
        createdAlarms.filter { alarm in
            alarm.matches(month: date.Month, day: date.Day, year: date.Year)
        }
    }
    
    private func alarms(for date: DateComponents) -> [Alarm] {
        guard let month = date.month,
              let day = date.day,
              let year = date.year else {
            return []
        }

        return createdAlarms.filter { alarm in
            alarm.matches(month: month, day: day, year: year)
        }
    }
}


struct DaySelectedCell: View{
    
    var item: DateSelected
    
    private var date: Date? {
        Calendar.current.date(from: DateComponents(
            year: item.Year,
            month: item.Month,
            day: item.Day
        ))
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "calendar")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Color.blue, in: RoundedRectangle(cornerRadius: 8))
            
            VStack(alignment: .leading, spacing: 3) {
                Text(primaryDateText)
                    .font(.headline)
                
                Text(secondaryDateText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
    
    private var primaryDateText: String {
        guard let date else {
            return "\(item.Month)/\(item.Day)/\(item.Year)"
        }
        
        return date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }
    
    private var secondaryDateText: String {
        guard let date else {
            return "Year \(item.Year)"
        }
        
        return date.formatted(.dateTime.year())
    }
}

struct SaveDatesView: View {
    
    @Environment(\.modelContext) var context
    
    @Query var datesPicked: [DateSelected]
    var dates: Set<DateComponents>
    
    var body: some View {
        Button{
            dates.forEach { item in
                let checkFlag = checkDatesForDups(
                    dates: datesPicked,
                    dateToCheck: item)
                if checkFlag == false {
                    context.insert(
                        DateSelected(
                            Month: item.month ?? 1,
                            Year: item.year ?? 1,
                            Day: item.day ?? 1))
                }
            }
            
            do {
                try context.save()
            } catch {
                print("Failed to save selected dates: \(error.localizedDescription)")
            }
        }label: {
            Text("Save")
        }
    }
    
    private func checkDatesForDups(dates: [DateSelected],
                                   dateToCheck: DateComponents) -> Bool {
        var value = false
        
        if !dates.isEmpty {
            dates.forEach{ item in
                if item.matches(
                    month: dateToCheck.month ?? 0,
                    day: dateToCheck.day ?? 0,
                    year: dateToCheck.year ?? 0
                ) {
                    value = true
                }
            }
        }
        
        return value
    }
}
