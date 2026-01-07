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
    private var statesByIndex: [GCControllerPlayerIndex: JoystickState] = [:]
    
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
        statesByIndex[controller.playerIndex] = (JoystickState(axes: [], buttonsBitMask: UInt64(),povs: [],))
        
        controller.handlerQueue = .main
        print("Registering controller: \(controller.vendorName ?? "unknown")")
        controllers.append(controller)
        if let gp = controller.extendedGamepad {
            print(gp)
            gp.valueChangedHandler = { gamepad, element in
                // Buttons
                if element == gamepad.buttonA && gamepad.buttonA.isPressed {
//                    if let bitmask:UInt64 = self.statesByIndex[controller.playerIndex]?
//                        .getButtonsBitMask()
                }
                else if element == gamepad.buttonB && gamepad.buttonB.isPressed { print("B") }
                else if element == gamepad.buttonX && gamepad.buttonX.isPressed { print("X") }
                else if element == gamepad.buttonY && gamepad.buttonY.isPressed { print("Y") }
                else if element == gamepad.leftShoulder && gamepad.leftShoulder.isPressed { print("Left shoulder") }
                else if element == gamepad.rightShoulder && gamepad.rightShoulder.isPressed { print("Right shoulder") }
                
                let dpadX = gamepad.dpad.xAxis.value.rounded()
                let dpadY = gamepad.dpad.yAxis.value.rounded()
                
                if dpadX > 0 {print("Dpad Right")}
                else if dpadX < 0 {print("Dpad Right")}
                if dpadY > 0 {print("Dpad Up")}
                else if dpadY < 0 {print("Dpad Down")}
                
                if element == gamepad.leftThumbstick && abs(gamepad.leftThumbstick.xAxis.value) > 0.005{
                    //print(gamepad.leftThumbstick.xAxis)
                }
                if element == gamepad.leftThumbstick && abs(gamepad.leftThumbstick.yAxis.value) > 0.005{
                    //print(gamepad.leftThumbstick.yAxis)
                }
                if element == gamepad.rightThumbstick && abs(gamepad.rightThumbstick.xAxis.value.rounded()) > 0.005{
                    //print(gamepad.rightThumbstick.xAxis)
                }
                if element == gamepad.rightThumbstick && abs(gamepad.rightThumbstick.yAxis.value.rounded()) > 0.005{
                    //print(gamepad.rightThumbstick.yAxis)
                }
            }
        }
    }
    
    
    
    private func disconnect(_ notification: Notification) {
        if let controller = notification.object as? GCController {
            for gc in controllers {
                if gc == controller {
                    print("Disconnecting controller: \(controller.vendorName ?? "unknown")")
                    controllers.remove(at: controllers.firstIndex(of: gc)!)
                }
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
}

final class JoystickState {
    private var axes: [Int8]
    private var buttonsBitMask: UInt64
    private var povs: [Int16]
    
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

enum ButtonBit: Int {
    // TODO Have to write a progam where I test all buttons and print it think is being pressed
    // to get the rigth values
    case a = 0
    case b = 1
    case x = 2
    case y = 3
    case leftShoulder = 4
    case rightShoulder = 5
    case rightStickButton = 6
    case leftStickButton = 7
    case start = 8
    case menue = 9
    // Add more if you want: menu/options/thumbstick buttons...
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

