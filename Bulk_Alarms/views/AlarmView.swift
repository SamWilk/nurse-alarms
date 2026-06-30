//
//  AlarmView.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//

import SwiftUI
import SwiftData
import UIKit

struct AlarmView: View {

    @Environment(\.modelContext) var modelContext
    @Environment(\.openURL) private var openURL

    @Query var alarmTimesArray: [AlarmTime]
    @Query var dateSelectedArray: [DateSelected]
    @Query var savedAlarms: [Alarm]

    @State private var selectedAlarm: Alarm?
    @State private var missingAlarmData: MissingAlarmData?
    @State private var isShowingNotificationInfo = false
    @State private var notificationStatus: AlarmNotificationStatus?
    @State private var testAlarmResult: TestAlarmResult?
    @State private var isSchedulingTestAlarm = false

    private var sortedAlarms: [Alarm] {
        savedAlarms.sorted { first, second in
            (first.date ?? .distantFuture) < (second.date ?? .distantFuture)
        }
    }

    private var pendingSelectedDates: [DateSelected] {
        return dateSelectedArray.filter {
            savedAlarm(matching: $0) == nil
        }
    }

    private var isShowingMissingAlarmAlert: Binding<Bool> {
        Binding {
            missingAlarmData != nil
        } set: { isShowing in
            if !isShowing {
                missingAlarmData = nil
            }
        }
    }

    private var pendingAlarmCount: Int {
        pendingSelectedDates.count * distinctAlarmTimes().count
    }

    private var setupSummaryIcon: String {
        pendingSelectedDates.isEmpty || distinctAlarmTimes().isEmpty ? "exclamationmark.triangle.fill" : "checkmark"
    }

    private var setupSummaryColor: Color {
        pendingSelectedDates.isEmpty || distinctAlarmTimes().isEmpty ? .orange : .green
    }

    private var setupSummaryTitle: String {
        if pendingSelectedDates.isEmpty && distinctAlarmTimes().isEmpty {
            return "Dates and times needed"
        }

        if pendingSelectedDates.isEmpty {
            return "Add dates before creating alarms"
        }

        if distinctAlarmTimes().isEmpty {
            return "Add alarm times before creating alarms"
        }

        return "\(pendingAlarmCount) alarms ready"
    }

    private var setupSummaryMessage: String {
        if savedAlarms.isEmpty {
            return "Selected dates and alarm times will be combined into scheduled alarms."
        }

        return "Create More adds selected dates and missing times without removing existing alarms."
    }

    var body: some View {
        alarmList
            .listStyle(.insetGrouped)
            .navigationTitle(savedAlarms.isEmpty ? "Create Alarms" : "Alarms")
            .sheet(item: $selectedAlarm) { alarm in
                AlarmSheet(currentAlarm: alarm)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .alert("Missing Alarm Details", isPresented: isShowingMissingAlarmAlert) {
                Button("Got It") {
                    missingAlarmData = nil
                }
            } message: {
                Text(missingAlarmData?.message ?? "")
            }
            .alert("Notification Reminder", isPresented: $isShowingNotificationInfo) {
                Button("OK") { }
            } message: {
                Text("Nurse Alarms uses iOS notifications. Keep your phone sound on and allow notifications so alarms can be heard.")
            }
            .alert(item: $testAlarmResult) { result in
                Alert(
                    title: Text(result.title),
                    message: Text(result.message),
                    dismissButton: .default(Text("OK"))
                )
            }
            .toolbar {
                alarmToolbar
            }
            .task {
                refreshNotificationStatus()
            }
    }

    private var alarmList: some View {
        List{
            setupSummarySection
            notificationStatusSection

            if !savedAlarms.isEmpty {
                createdAlarmsSection
            }
        }
    }

    private var setupSummarySection: some View {
        Section {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: setupSummaryIcon)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(setupSummaryColor, in: RoundedRectangle(cornerRadius: 8))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(setupSummaryTitle)
                            .font(.headline)

                        Text(setupSummaryMessage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 8) {
                    AlarmSetupMetric(title: "Dates", value: pendingSelectedDates.count)
                    AlarmSetupMetric(title: "Times", value: distinctAlarmTimes().count)
                    AlarmSetupMetric(title: "Ready", value: pendingAlarmCount)
                }

                Button {
                    createAlarmsButtonTapped()
                } label: {
                    Label(savedAlarms.isEmpty ? "Create Alarms" : "Create More", systemImage: "plus")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.vertical, 6)
        } header: {
            Text("Alarm Setup")
        } footer: {
            Text("Notifications depend on iOS settings. Keep sound on and allow notifications.")
        }
    }

    private var notificationStatusSection: some View {
        Section {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: notificationStatus?.iconName ?? "bell")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(notificationStatusColor, in: RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 4) {
                    Text(notificationStatus?.title ?? "Checking Notifications")
                        .font(.headline)

                    Text(notificationStatus?.detail ?? "Reviewing iOS notification settings.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 6)

            if notificationStatus?.authorizationStatus == .notDetermined {
                Button {
                    AlarmNotificationService.requestPermissions {
                        refreshNotificationStatus()
                    }
                } label: {
                    Label("Allow Notifications", systemImage: "bell.badge")
                }
            }

            if notificationStatus?.authorizationStatus == .denied {
                Button {
                    openAppSettings()
                } label: {
                    Label("Open Settings", systemImage: "gear")
                }
            }

            Button {
                scheduleTestAlarm()
            } label: {
                if isSchedulingTestAlarm {
                    Label("Scheduling Test Alarm", systemImage: "clock")
                } else {
                    Label("Test Alarm", systemImage: "bell.and.waves.left.and.right")
                }
            }
            .disabled(isSchedulingTestAlarm || notificationStatus?.isAuthorized != true)
        } header: {
            Text("Notifications")
        } footer: {
            Text("Test Alarm schedules a notification 10 seconds from now using the app's alarm sound.")
        }
    }

    private var createdAlarmsSection: some View {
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
            createdAlarmsHeader
        }
    }

    private var createdAlarmsHeader: some View {
        HStack {
            Text("Created Alarms")
            Spacer()
            Text("\(savedAlarms.count)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityLabel("\(savedAlarms.count) created alarms")
        }
    }

    @ToolbarContentBuilder
    private var alarmToolbar: some ToolbarContent {
        if !savedAlarms.isEmpty {
            ToolbarItemGroup(placement: .topBarTrailing){
                Button {
                    isShowingNotificationInfo = true
                } label: {
                    Image(systemName: "info.circle")
                }
            }

            ToolbarItemGroup(placement: .topBarLeading){
                Button(role: .destructive) {
                    deleteAllAlarms()
                } label: {
                    Text("Delete All")
                }
            }
        }
    }

    private func createAlarmsButtonTapped() {
        let uniqueTimes = distinctAlarmTimes()

        if pendingSelectedDates.isEmpty || uniqueTimes.isEmpty {
            missingAlarmData = MissingAlarmData(
                isMissingDates: pendingSelectedDates.isEmpty,
                isMissingTimes: uniqueTimes.isEmpty
            )
            return
        }

        saveAlarmObjects(alarmsToSave: createAlarmObjects())
    }

    private var notificationStatusColor: Color {
        guard let notificationStatus else {
            return .gray
        }

        return notificationStatus.isAuthorized ? .green : .orange
    }

    private func refreshNotificationStatus() {
        AlarmNotificationService.loadStatus { status in
            notificationStatus = status
        }
    }

    private func scheduleTestAlarm() {
        isSchedulingTestAlarm = true

        AlarmNotificationService.scheduleTestNotification { result in
            isSchedulingTestAlarm = false

            switch result {
            case .success:
                testAlarmResult = TestAlarmResult(
                    title: "Test Alarm Scheduled",
                    message: "You should receive a test alarm notification in about 10 seconds."
                )
            case .failure(let error):
                testAlarmResult = TestAlarmResult(
                    title: "Test Alarm Failed",
                    message: error.localizedDescription
                )
            }

            refreshNotificationStatus()
        }
    }

    private func openAppSettings() {
        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
            openURL(settingsURL)
        }
    }

    func createAlarmObjects() -> [Alarm] {

        var newAlarms: [Alarm] = []
        let uniqueTimes = distinctAlarmTimes()

        for date in pendingSelectedDates {
            let newAlarmObj = Alarm(AlarmTime: [],
                                    month: date.Month,
                                    year: date.Year,
                                    day: date.Day)

            for time in uniqueTimes {
                let newTime: AlarmTime = AlarmTime(time: time.time)
                newAlarmObj.alarmTimes.append(newTime)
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
            var newlyInsertedAlarms: [Alarm] = []

            for alarm in alarmsToSave {
                if let existingAlarm = savedAlarm(matchingMonth: alarm.month, day: alarm.day, year: alarm.year) {
                    appendMissingTimes(from: alarm, to: existingAlarm)
                } else {
                    modelContext.insert(alarm)
                    newlyInsertedAlarms.append(alarm)
                }
            }

            deleteUnreferencedSelectedDates(keeping: savedAlarms + newlyInsertedAlarms)

            try modelContext.save()
            AlarmNotificationService.reschedule(for: savedAlarms + newlyInsertedAlarms)
        } catch {
            print("Failed to save alarms: \(error.localizedDescription)")
        }
    }

    private func deleteUnreferencedSelectedDates(keeping alarms: [Alarm]) {
        dateSelectedArray
            .filter { date in
                !alarms.contains {
                    $0.matches(month: date.Month, day: date.Day, year: date.Year)
                }
            }
            .forEach { modelContext.delete($0) }
    }

    private func savedAlarm(matching date: DateSelected) -> Alarm? {
        savedAlarm(matchingMonth: date.Month, day: date.Day, year: date.Year)
    }

    private func savedAlarm(matchingMonth month: Int, day: Int, year: Int) -> Alarm? {
        savedAlarms.first { alarm in
            alarm.matches(month: month, day: day, year: year)
        }
    }

    private func appendMissingTimes(from sourceAlarm: Alarm, to existingAlarm: Alarm) {
        for time in sourceAlarm.alarmTimes {
            if !existingAlarm.containsTime(matching: time.time) {
                existingAlarm.alarmTimes.append(AlarmTime(time: time.time))
            }
        }
    }

    private func deleteAllAlarms() {
        AlarmNotificationService.cancel(for: savedAlarms)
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

        AlarmNotificationService.cancel(for: [alarm])
        modelContext.delete(alarm)

        do {
            try modelContext.save()
        } catch {
            print("Failed to delete alarm: \(error.localizedDescription)")
        }
    }

    private func timeKey(for time: Date) -> String {
        Alarm.timeKey(for: time)
    }
}

private struct MissingAlarmData: Identifiable {

    let id = UUID()
    let isMissingDates: Bool
    let isMissingTimes: Bool

    var message: String {
        switch (isMissingDates, isMissingTimes) {
        case (true, true):
            return "Add at least one date and one alarm time before creating alarms."
        case (true, false):
            return "Add at least one date before creating alarms."
        case (false, true):
            return "Add at least one alarm time before creating alarms."
        case (false, false):
            return ""
        }
    }
}

private struct TestAlarmResult: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

private struct AlarmSetupMetric: View {

    let title: String
    let value: Int

    var body: some View {
        VStack(spacing: 3) {
            Text("\(value)")
                .font(.headline.monospacedDigit())

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }
}

struct AlarmDateCard: View {

    var alarm: Alarm

    private var date: Date? { alarm.date }

    private var sortedTimes: [AlarmTime] {
        alarm.sortedUniqueTimes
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
            return "\(alarm.month)/\(alarm.day)/\(alarm.year)"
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

}
