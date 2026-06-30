//
//  DateSelected.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 12/19/24.
//

import Foundation
import SwiftData

@Model
final class DateSelected{
    
    var Month: Int
    var Year: Int
    var Day: Int
    
    init(Month: Int, Year: Int, Day: Int) {
        self.Month = Month
        self.Year = Year
        self.Day = Day
    }

    func matches(month: Int, day: Int, year: Int) -> Bool {
        Month == month && Day == day && Year == year
    }
    
}
