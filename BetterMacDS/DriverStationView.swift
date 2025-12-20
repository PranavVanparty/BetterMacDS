//
//  DriverStationView.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/20/25.
//
import SwiftUI

struct DriverStationView: View {
    @StateObject private var vm = DriverStationViewModel()
    @State private var loop: DriverStationLoop?

    var body: some View {
        VStack(spacing: 16) {
            // Enable/Disable
            Toggle("Enable", isOn: Binding(
                get: { !vm.control.contains(.disabled) },
                set: { isOn in
                    var new = vm.control
                    if isOn {
                        new.remove(.disabled)
                    } else {
                        new.insert(.disabled)
                    }
                    vm.control = new
                }
            ))

            // Mode buttons
            HStack {
                Button("Teleop") {
                    var flags = vm.control
                    flags.remove([.autonomous, .test])
                    flags.insert(.teleop)
                    vm.control = flags
                }
                Button("Autonomous") {
                    var flags = vm.control
                    flags.remove([.teleop, .test])
                    flags.insert(.autonomous)
                    vm.control = flags
                }
                Button("Test") {
                    var flags = vm.control
                    flags.remove([.teleop, .autonomous])
                    flags.insert(.test)
                    vm.control = flags
                }
            }
            
        }
        .padding()
    }
}

#Preview {
    DriverStationView()
}

