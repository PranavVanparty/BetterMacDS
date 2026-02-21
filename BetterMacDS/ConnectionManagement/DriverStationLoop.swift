//
//  DriverStationLoop.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/20/25.
//
import Foundation
internal import GameController

final class DriverStationLoop {
    private let dsUDP: DriverStationUDP
    private let dsTCP: DriverStationTCP
    private let udpPort: UInt16 = 1110
    private let tcpPort: UInt16 = 1740
    init(host: String, model: DriverStationViewModel, jm: JoystickManager) {
        dsUDP = DriverStationUDP(
            host: host,
            port:  udpPort,
            model: model,
            jm: jm
        )
        dsTCP = DriverStationTCP(
            host: host,
            port: tcpPort,
            model: model,
            joystickManger: jm
        )
    }
    
    func start() {
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            return
        }
        dsTCP.sendControllerInitPacket()
        dsUDP.start()
    }
    
    func stop() {
        dsUDP.stop()
    }
}

final class DriverStationUDP {
    private let udpSender: UDPSender
    private var timer: DispatchSourceTimer?
    private var sequenceNumber: UInt16 = 0
    private let model: DriverStationViewModel
    private let jm: JoystickManager
    
    init(host: String, port: UInt16, model: DriverStationViewModel, jm: JoystickManager) {
        self.udpSender = UDPSender(host: host, port:  port)
        self.model = model
        self.jm = jm
    }
    
    private func sendInitialPacket() {
        self.sequenceNumber &+= 1
        
        let dateTag = DateTag(date: Date(), timeZone: .current)
        let timezoneTag = TimezoneTag(identifier: TimeZone.current.identifier)
        
        // This packet specifically contains the one-time tags.
        let UDPPacket = DriverStationUDPPacket(
            sequenceNumber: self.sequenceNumber,
            control: self.model.control,
            request: self.model.request,
            alliance: self.model.alliance,
            tags: [dateTag, timezoneTag]
        )
        
        var data = Data()
        data.append(UDPPacket.serialize())
        self.udpSender.send(data)
    }
    
    func start() {
        udpSender.start { [weak self] in
            self?.sendInitialPacket()
        }
        
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global())
        timer.schedule(deadline: .now(), repeating: .milliseconds(20))

        timer.setEventHandler { [weak self] in
            guard let self = self else { return }
            self.sequenceNumber &+= 1 // Wraps around overflow
            
            // Use thread-safe method to get state
            var packet: DriverStationUDPPacket = DriverStationUDPPacket(
                sequenceNumber: self.sequenceNumber,
                commVersion: 0x01,
                control: self.model.control,
                request: self.model.request,
                alliance: self.model.alliance,
                tags: [])
            
            if let state = jm.getState(for: .index1){
                let joystickTag: JoystickTag = JoystickTag(
                    axes: state.getAxes(),
                    buttonsBitMask: state.getButtonsBitMask(),
                    povs: state.getPovs(),
                    buttonCount: state.getButtonCount()
                )
                packet = DriverStationUDPPacket(
                    sequenceNumber: self.sequenceNumber,
                    commVersion: 0x01,
                    control: self.model.control,
                    request: self.model.request,
                    alliance: self.model.alliance,
                    tags: [joystickTag]
                )
            }
            
            //print(self.model.control)
            
            let data = packet.serialize()
            self.udpSender.send(data)
        }
        self.timer = timer
        timer.resume()
    }
    
    func stop() {
        timer?.cancel()
        timer = nil
        udpSender.stop()
    }
}

final class DriverStationTCP {
    private let tcpSender: TCPSender
    private unowned let jm: JoystickManager
    private var started = false
    private let fallbackAxisTypes: [AxisType] = [.x, .y, .z, .twist, .throttle, .throttle]
    private let fallbackAxisCount: UInt8 = 6
    private let fallbackButtonCount: UInt8 = 32
    private let fallbackPovCount: UInt8 = 1

    init(host: String, port: UInt16, model: DriverStationViewModel, joystickManger: JoystickManager) {
        tcpSender = TCPSender(host: host, port: port)
        jm = joystickManger
    }
    
    public func sendControllerInitPacket() {
        var tags: [TCPTags] = []
        for controller in jm.controllers {
            if controller.extendedGamepad == nil {
                print("Not a gamepad:  \(controller.vendorName ?? "Unknown")")
                continue
            }
            let state = jm.getState(for: controller.playerIndex)
            let axisCount = UInt8(state?.getAxes().count ?? Int(fallbackAxisCount))
            let povCount = UInt8(state?.getPovs().count ?? Int(fallbackPovCount))
            let axisTypes = Array(fallbackAxisTypes.prefix(Int(axisCount)))
            let isXbox = controller.vendorName?.contains("Xbox") == true ? true : true
            let buttonCount = isXbox ? 32 : state?.getButtonCount() ?? fallbackButtonCount
            let index = controller.playerIndex.rawValue - 1 == -1 ? 0 : controller.playerIndex.rawValue - 1
            tags.append(
                JoystickDescriptor(
                    index: UInt8(index),
                    isXbox: isXbox,
                    controllerType: ControllerType.HIDGamepad,
                    name:  "\(controller.vendorName ??  "Unknown")",
                    axisCount: axisCount,
                    axisTypes: axisTypes,
                    buttonCount: buttonCount,
                    POVCount: povCount
                )
            )
        }
        var packet = DriverStationTCPPacket(ID: 0x02, tags:  tags)
        // Send the controller init packet and wait for an application-layer
        // acknowledgement from the robot/server before calling onReady.
        tcpSender.send(packet.serialize()) 
    }
    
    func send(data: Data, onReady: (() -> Void)? = nil) {
        if !started{
            tcpSender.start {
                onReady?()
            }
            started = true
        }
        tcpSender.send(data)
    }
    func checkForAcknowledgement() -> Bool {
        return false
    }
}
