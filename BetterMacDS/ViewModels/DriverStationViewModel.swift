//
//  DriverStationViewModel.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/20/25.
//

internal import Combine
import Foundation

// Todo: add the timezone and date
final class DriverStationViewModel: ObservableObject {
    // UI-updated state
    @Published var control: ControlFlags = [.teleop,.disabled]
    @Published var request: RequestFlags = [.none]
    @Published var alliance: Alliance = Alliance(color: .blue, station: 1)
    @Published var joystickTag: JoystickTag = JoystickTag(axes: [], buttonsBitMask: 0, povs: [])
    @Published var dateTag: DateTag = DateTag(date: Date())
    @Published var timezoneTag: TimezoneTag = TimezoneTag(identifier: TimeZone.current.identifier)

    // Helper to toggle buttons in the bitmask
    func setButton(_ index: Int, pressed: Bool) {
        if pressed {
            joystickTag.buttonsBitMask |= (1 << index)
        } else {
            joystickTag.buttonsBitMask &= ~(1 << index)
        }
    }

    // Helper to set an axis value (0-based index)
    func setAxis(_ index: Int, value: Int8) {
        var axes = joystickTag.axes
        if index >= axes.count {
            axes.append(contentsOf: Array(repeating: 0, count: index - axes.count + 1))
        }
        axes[index] = value
        joystickTag = JoystickTag(axes: axes, buttonsBitMask: joystickTag.buttonsBitMask, povs: joystickTag.povs)
    }
}
