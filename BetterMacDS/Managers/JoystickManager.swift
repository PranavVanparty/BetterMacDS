//
//  JoystickManager.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/21/25.
//

import Foundation
internal import GameController
import SwiftUI
import Swift

final class JoystickManager {
    //private unowned let viewModel: DriverStationViewModel
    
    var controllers:[GCController] = []
    var statesByIndex: [GCControllerPlayerIndex: JoystickState] = [:]
    
    init(/*viewModel: DriverStationViewModel*/) {
        //self.viewModel = viewModel
        startMonitoring()
    }
    
    private func startMonitoring() {
        NotificationCenter.default.addObserver(
            forName: .GCControllerDidConnect,
            object: nil,
            queue: .main,
        ) { (notification) in
            guard let _controller = notification.object as? GCController else {return}
            print("Controller Connected: \(_controller.vendorName ?? "unknown")")
            self.register(_controller)
        }
        NotificationCenter.default.addObserver(
            forName: .GCControllerDidDisconnect,
            object: nil,
            queue: .main,
        ) { note in
            self.disconnect(note)
        }
        // In init()
        for controller in GCController.controllers() {
            print("Already connected: \(controller.vendorName ?? "unknown")")
            register(controller)
        }
        GCController.startWirelessControllerDiscovery {
            print("Discovery finished")
        }
    }
    
    private func register(_ controller: GCController) {
        controller.playerIndex = nextFreeIndex()
        
        controller.handlerQueue = .main
        print("Registering controller: \(controller.vendorName ?? "unknown")")
        controllers.append(controller)
        if let gp = controller.extendedGamepad {
            print(gp)
            updateState(for: gp)
            gp.valueChangedHandler = {
                gamepad,
                element in
                // Buttons
//                if element == gamepad.buttonA{
//                    if let state = self.statesByIndex[controller.playerIndex] {
//                        if gamepad.buttonA.isPressed {
//                            state.setButtonsBitMask(newMask: self.set(state.getButtonsBitMask(), 0, true))  // Cross / south
//                        }
//                        else {
//                            state.setButtonsBitMask(newMask: self.set(state.getButtonsBitMask(), 0, false))  // Cross / south
//                        }
//                    }
//                }
                self.updateState(for: gp)
            }
        }
    }
    
    
    
    // In JoystickManager.swift, modify disconnect(_ notification:)
    private func disconnect(_ notification: Notification) {
        if let controller = notification.object as? GCController {
            if let index = controllers.firstIndex(of: controller) { // Safely find the index
                print("Disconnecting controller: \(controller.vendorName ?? "unknown")")
                controllers.remove(at: index) // Safely remove
                // Also remove from statesByIndex
                let playerIndex = controller.playerIndex
                statesByIndex.removeValue(forKey: playerIndex)
            }
        }
    }
    
    public func getControllers() -> [GCController] {
        return controllers
    }
    
    private func nextFreeIndex() -> GCControllerPlayerIndex {
        let all: [GCControllerPlayerIndex] = [
            .index1,
            .index2,
            .index3,
            .index4
        ]
        let used = Set(controllers.compactMap { $0.playerIndex })
        return all.first { !used.contains($0) } ?? .index1
    }
    
    private func int8Axis(_ v: Float) -> Int8 {
        return Int8(max(-127, min(127, lrintf(v * 127.0))))
    }
    
    private func set(_ buttons: UInt64, _ idx: Int, _ pressed: Bool) -> UInt64 {
        var buttons = buttons
        if pressed { buttons |= (1 << idx) } else { buttons &= ~(1 << idx) }
        return buttons
    }
    
    func updateState(for pad: GCExtendedGamepad) {
        // Axes
        guard let controller = pad.controller else {
            return
        }
        let axes: [Int8] = [
            int8Axis(pad.leftThumbstick.xAxis.value),
            int8Axis(pad.leftThumbstick.yAxis.value),
            int8Axis(pad.rightThumbstick.xAxis.value),
            int8Axis(pad.rightThumbstick.yAxis.value),
            int8Axis(pad.leftTrigger.value),
            int8Axis(pad.rightTrigger.value)
        ]
        
        // Buttons bitmask
        var buttons: UInt64 = 0
        func set(_ idx: Int, _ pressed: Bool) {
            if pressed { buttons |= (1 << idx) } else { buttons &= ~(1 << idx) }
        }
        set(0, pad.buttonA.isPressed)   // Cross / south
        set(1, pad.buttonB.isPressed)   // Circle / east
        set(2, pad.buttonX.isPressed)   // Square / west
        set(3, pad.buttonY.isPressed)   // Triangle / north
        set(4, pad.leftShoulder.isPressed)
        set(5, pad.rightShoulder.isPressed)
        set(6, pad.leftTrigger.isPressed)   // optional trigger-as-button
        set(7, pad.rightTrigger.isPressed)
        set(8, pad.leftThumbstickButton?.isPressed ?? false)
        set(9, pad.rightThumbstickButton?.isPressed ?? false)
        set(10, pad.buttonOptions?.isPressed ?? false) // Options
        set(11, pad.buttonHome?.isPressed ?? false)    // PS
        //set(12, pad.touchpadButton?.isPressed ?? false)
        
        // POV from dpad
        let dx = pad.dpad.xAxis.value
        let dy = pad.dpad.yAxis.value
        let pov: Int16
        if dx == 0 && dy == 0 {
            pov = -1
        } else {
            // Snap to 8-way
            let angle = atan2(dy, dx) * 180.0 / .pi   // -180..180
            let snapped = (round(angle / 45.0) * 45.0).truncatingRemainder(dividingBy: 360)
            let normalized = snapped < 0 ? snapped + 360 : snapped
            pov = Int16(normalized)
        }
        
        //let tag = JoystickTag(axes: axes, buttonsBitMask: buttons, povs: [pov])
        
        // Store by controller.playerIndex
        statesByIndex[controller.playerIndex] = JoystickState(
            axes: axes,
            buttonsBitMask: buttons,
            povs: [pov])
    }
    
    final class JoystickState {
        private var axes: [Int8] = [0]
        private var buttonsBitMask: UInt64 = UInt64()
        private var povs: [Int16] = [0]
        
        init(axes: [Int8], buttonsBitMask: UInt64, povs: [Int16]) {
            self.axes = axes
            self.buttonsBitMask = buttonsBitMask
            self.povs = povs
        }
        
        func getAxesAsFloats() -> [Float] {
            var floatArr:[Float] = []
            for axis in self.axes {
                floatArr.append(Float(axis))
            }
            return floatArr
        }
        func setButtonsBitMask(newMask: UInt64) {
            self.buttonsBitMask = newMask
        }
        func getButtonsBitMask() -> UInt64{
            return self.buttonsBitMask
        }
        func getAxes() -> [Int8] {
            return self.axes
        }
        func setAxes(arr: [Int8]) {
            self.axes = arr
        }
        func getPovs() -> [Int16] {
            return self.povs
        }
        func setPovs(arr: [Int16]) {
            self.povs = arr
        }
    }
}

struct Test: View {
    let manager = JoystickManager()
    var body: some View {
        VStack {
            
        }.padding(200)
    }
}

#Preview {
    Test()
}
