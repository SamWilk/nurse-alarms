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
    var DateSelected: DateSelected
    var HasRun: Bool = false
    var IsOn: Bool = true
    
    init(AlarmTime: [AlarmTime], DateSelected: DateSelected) {
        self.AlarmTime = AlarmTime
        self.DateSelected = DateSelected
    }
}
