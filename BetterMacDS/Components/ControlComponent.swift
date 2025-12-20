//
//  ControlComponent.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/20/25.
//

import SwiftUI

struct ControlComponent: View {
    @Binding var robotState: RobotState
    var vm: DriverStationViewModel
    var body: some View {
        HStack{
            ForEach(RobotState.allCases) { state in // Enable/Disable buttons
                Button(
                    action: {robotState = state; controlButtonTapped(state: state, vm: vm)}) {
                    Spacer()
                    Text(state.rawValue)
                        .foregroundStyle(state == .disabled ? .red : .green)
                        .bold()
                        .tag(state)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        Spacer()
                }
                .background(Color.black)
                .frame(width: 100, height: 50, alignment: .center)
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(.white.opacity(0.6), lineWidth: 2)
                )
            }
        }
    }
}

func controlButtonTapped(state: RobotState, vm: DriverStationViewModel) {
    switch state {
    case .enabled:
        vm.control.remove(.disabled); vm.control.insert(.enabled)
    case .disabled:
        vm.control.insert(.disabled); vm.control.remove(.enabled)
    }
}

#Preview {
    @Previewable @State var robotState: RobotState = .disabled
    let vm = DriverStationViewModel()
    return ControlComponent(robotState: $robotState, vm: vm)
}
