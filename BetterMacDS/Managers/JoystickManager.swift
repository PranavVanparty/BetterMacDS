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
        private var controllerIds: Set<ObjectIdentifier> = []
        private var _statesByIndex: [GCControllerPlayerIndex: JoystickState] = [:]
        private let statesLock = NSLock()
        // Thread-safe accessor
            var statesByIndex:  [GCControllerPlayerIndex:  JoystickState] {
                get {
                    statesLock.lock()
                    defer { statesLock.unlock() }
                    return _statesByIndex
                }
                set {
                    statesLock.lock()
                    defer { statesLock.unlock() }
                    _statesByIndex = newValue
                }
            }
            
        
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
                if self.controllers.contains(_controller) { return }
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
            let controllerId = ObjectIdentifier(controller)
            if controllerIds.contains(controllerId) { return }
            controllerIds.insert(controllerId)
            controller.playerIndex = nextFreeIndex()
            
            controller.handlerQueue = .main
            print("Registering controller: \(controller.vendorName ?? "unknown")")
            controllers.append(controller)
            if let gp = controller.extendedGamepad {
                print(gp)
                updateState(for: gp)
                if let state = getState(for: controller.playerIndex) {
                    print("[Joystick] index=\(controller.playerIndex.rawValue) axes=\(state.getAxes().count) buttons=\(state.getButtonCount()) povs=\(state.getPovs().count)")
                }
                gp.valueChangedHandler = {
                    _,
                    element in
                    print("Changed element: \(element)")
                    self.updateState(for: gp)
                }
            }
        }
        
        
        
        // In JoystickManager.swift, modify disconnect(_ notification:)
        private func disconnect(_ notification: Notification) {
            if let controller = notification.object as? GCController {
                let controllerId = ObjectIdentifier(controller)
                controllerIds.remove(controllerId)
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
        
        // Add a thread-safe method to get state for a specific index
        func getState(for index: GCControllerPlayerIndex) -> JoystickState?  {
            statesLock.lock()
            defer { statesLock.unlock() }
            return _statesByIndex[index]
        }
        
        // Add a thread-safe method to set state
        func setState(_ state: JoystickState, for index: GCControllerPlayerIndex) {
            statesLock.lock()
            defer { statesLock.unlock() }
            _statesByIndex[index] = state
        }
            
        
        func updateState(for pad: GCExtendedGamepad) {
            
            guard let controller = pad.controller else {
                return
            }
            var isXbox = true
            if let name = pad.controller?.vendorName {
                if name.contains("DualShock") || name.contains("DualSense") { isXbox = false }
            }
            
            // Axes
            var axes:[Int8] = []
            if isXbox {
                axes = [
                    int8Axis(pad.leftThumbstick.xAxis.value),
                    int8Axis(pad.leftThumbstick.yAxis.value),
                    int8Axis(pad.leftTrigger.value),
                    int8Axis(pad.rightTrigger.value),
                    int8Axis(pad.rightThumbstick.xAxis.value),
                    int8Axis(pad.rightThumbstick.yAxis.value),
                ]
            }
            else {
                axes = [
                    int8Axis(pad.leftThumbstick.xAxis.value),
                    int8Axis(pad.leftThumbstick.yAxis.value),
                    int8Axis(pad.rightThumbstick.xAxis.value),
                    int8Axis(pad.leftTrigger.value),
                    int8Axis(pad.rightTrigger.value),
                    int8Axis(pad.rightThumbstick.yAxis.value),
                ]
            }
            
            // Buttons bitmask
            var buttons: UInt64 = 0
            func setButton(_ idx: Int, _ pressed: Bool) {
                if pressed { buttons |= (1 << idx) } else { buttons &= ~(1 << idx) }
            }

            if isXbox {
                setButton(0, pad.buttonA.isPressed)
                setButton(1, pad.buttonB.isPressed)
                setButton(2, pad.buttonX.isPressed)
                setButton(3, pad.buttonY.isPressed)
                setButton(4, pad.leftShoulder.isPressed)
                setButton(5, pad.rightShoulder.isPressed)
                setButton(6, pad.buttonMenu.isPressed)
                setButton(7, pad.buttonOptions?.isPressed ?? false)
                setButton(8, pad.leftThumbstickButton?.isPressed ?? false) // Doesn't work
                setButton(9, pad.rightThumbstickButton?.isPressed ?? false) // Doesn't work
                
//                setButton(24, pad.buttonA.isPressed)
//                setButton(25, pad.buttonB.isPressed)
//                setButton(26, pad.buttonX.isPressed)
//                setButton(27, pad.buttonY.isPressed)
//                setButton(28, pad.leftShoulder.isPressed)
//                setButton(29, pad.rightShoulder.isPressed)
//                setButton(30, pad.buttonMenu.isPressed)
//                setButton(31, pad.buttonOptions?.isPressed ?? false)
//                setButton(32, pad.leftThumbstickButton?.isPressed ?? false) // Doesn't work
//                setButton(33, pad.rightThumbstickButton?.isPressed ?? false) // Doesn't work
            } else {
                // Playstation Values

                // MSB - First
                setButton(0, pad.buttonB.isPressed)
                setButton(1, pad.buttonA.isPressed)
                setButton(2, pad.buttonX.isPressed)
                setButton(3, pad.buttonY.isPressed)
                setButton(4, pad.leftShoulder.isPressed)
                setButton(5, pad.rightShoulder.isPressed)
                setButton(6, pad.leftTrigger.isPressed)
                setButton(7, pad.rightTrigger.isPressed)
                setButton(8, pad.buttonOptions?.isPressed ?? false)
                setButton(9, pad.buttonMenu.isPressed)
                setButton(10, pad.leftThumbstickButton?.isPressed ?? false)
                setButton(11, pad.rightThumbstickButton?.isPressed ?? false)
                setButton(12, pad.buttonHome?.isPressed ?? false)
                if let ps4 = pad as? GCDualShockGamepad {
                    setButton(13, ps4.touchpadButton.isPressed)
                    print(ps4.touchpadButton.isPressed)
                }
                // LSB - First
//                setButton(0, pad.buttonOptions?.isPressed ?? false)
//                setButton(1, pad.buttonMenu.isPressed) // Apperently 1 doesn't do anything
//                setButton(2, pad.leftThumbstickButton?.isPressed ?? false)
//                setButton(3, pad.rightThumbstickButton?.isPressed ?? false)
//                //setButton(4, pad.leftShoulder.isPressed) // Apperently 4 doesn't do anything
//                //setButton(5, pad.rightShoulder.isPressed) // Apperently 5 doesn't do anything either
//                setButton(6, pad.leftTrigger.isPressed)
//                setButton(7, pad.rightTrigger.isPressed)
//                setButton(8, pad.buttonB.isPressed)
//                setButton(9, pad.buttonA.isPressed)
//                setButton(10, pad.buttonX.isPressed)
//                setButton(11, pad.buttonY.isPressed)
//                setButton(12, pad.leftShoulder.isPressed)
//                setButton(13, pad.rightShoulder.isPressed)
//                setButton(14, pad.buttonHome?.isPressed ?? false)
//                if let ps4 = pad as? GCDualShockGamepad {
//                    setButton(15, ps4.touchpadButton.isPressed)
//                    print(ps4.touchpadButton.isPressed)
//                }
            }
            
            // POV from dpad
            let dx = pad.dpad.xAxis.value
            let dy = pad.dpad.yAxis.value
            let pov: Int16
            if dx == 0 && dy == 0 {
                pov = -1
            } else {
                var ang = 0
                if(dx != 0) {
                    if(dx == 1) { ang += 90 }
                    if(dx == -1) { ang += 270 }
                }
                if(dy != 0) { if(dy == -1) { ang += 180 } }
                
                pov = Int16(ang)
                //print("[Debug] \(pov)")
            }
            
            
            let buttonCount: UInt8
            if isXbox {
                buttonCount = 10
            } else {
                buttonCount = 16
            }
            //let tag = JoystickTag(axes: axes, buttonsBitMask: buttons, povs: [pov])
            // Store by controller.playerIndex
            statesByIndex[controller.playerIndex] = JoystickState(
                axes: axes,
                buttonsBitMask: buttons,
                povs: [pov],
                buttonCount: buttonCount
            )
        }
        
        final class JoystickState {
            private var axes: [Int8] = [0]
            private var buttonsBitMask: UInt64 = UInt64()
            private var povs: [Int16] = [0]
            private var buttonCount: UInt8 = 0
            
            init(axes: [Int8], buttonsBitMask: UInt64, povs: [Int16], buttonCount: UInt8) {
                self.axes = axes
                self.buttonsBitMask = buttonsBitMask
                self.povs = povs
                self.buttonCount = buttonCount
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
            func setButtonCount(count: UInt8) {
                self.buttonCount = count
            }
            func getButtonCount() -> UInt8 {
                return self.buttonCount
            }
        }
    }

    struct Test: View {
        let manager = JoystickManager()
        var body: some View {
            VStack {
                Text("Connected Controllers: \(manager.getControllers().count)")
            }.padding(200)
        }
    }

    #Preview {
        Test()
    }
