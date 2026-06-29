//
//  AlarmTime.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//

import Foundation
import SwiftData

@Model
final class AlarmTime {
    
    var time: Date
    var isOn: Bool = true
    
    init(time: Date) {
        self.time = time
    }
}
