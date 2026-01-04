//
//  JoystickManager.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/21/25.
//

import Foundation
import GameController
import SwiftUI

final class JoystickManager {
    //private unowned let viewModel: DriverStationViewModel
    
    var controllers:[GCController] = []
    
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
        controller.playerIndex = controllers.count == 0 ? .index1 : (controllers.count == 1 ? .index2 : (controllers.count == 2 ? .index3 : .index4))
        controller.handlerQueue = .main
        print("Registering controller: \(controller.vendorName ?? "unknown")")
        controllers.append(controller)
        if let gp = controller.extendedGamepad {
            print(gp)
            gp.valueChangedHandler = { gamepad, element in
                // Buttons
                if element == gamepad.buttonA && gamepad.buttonA.isPressed { print("A") }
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
                
                if element == gamepad.leftThumbstick && abs(gamepad.leftThumbstick.xAxis.value.rounded()) > 0.005{
                    //print(gamepad.leftThumbstick.xAxis)
                }
                if element == gamepad.leftThumbstick && abs(gamepad.leftThumbstick.yAxis.value.rounded()) > 0.005{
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
