//
//  DriverStationViewModel.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/20/25.
//

internal import Combine
import Foundation
final class DriverStationViewModel: ObservableObject {
    // UI-updated state
    @Published var control: ControlFlags = []  // default to teleop mode
    @Published var request: RequestFlags = []
    @Published var alliance: Alliance = Alliance(color: .blue, station: 1)
    @Published var jm: JoystickManager = JoystickManager()
    @Published var dateTag: DateTag = DateTag(date: Date())
    @Published var timezoneTag: TimezoneTag = TimezoneTag(identifier: TimeZone.current.identifier)
}
