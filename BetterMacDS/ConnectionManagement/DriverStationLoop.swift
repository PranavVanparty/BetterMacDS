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
    init(host: String, port: UInt16, model: DriverStationViewModel, jm: JoystickManager) {
        dsUDP = DriverStationUDP(host: host, port: port, model: model, jm: jm)
        dsTCP = DriverStationTCP(host: host, port: port, model: model, joystickManger: jm)
    }
    
    func start() {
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
    private  let model: DriverStationViewModel
    private let jm: JoystickManager
    
    init(host: String, port: UInt16, model: DriverStationViewModel, jm: JoystickManager) {
        self.udpSender = UDPSender(host: host, port: port)
        self.model = model
        self.jm = jm
    }
    
    private func sendInitialPacket() {
        self.sequenceNumber &+= 1
        
        let dateTag = DateTag(date: Date(), timeZone: .current)
        let timezoneTag = TimezoneTag(identifier: TimeZone.current.identifier)
        
        // This  packet specifically contains the one-time tags.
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
            guard let self = self else {return}
            self.sequenceNumber &+= 1 //Wraps around overflow
            
            let joystickTag: JoystickTag = JoystickTag(
                axes: jm.statesByIndex[.index1]?.getAxes() ?? [0,0,0,0],
                buttonsBitMask: jm.statesByIndex[.index1]?.getButtonsBitMask() ?? 0,
                povs: jm.statesByIndex[.index1]?.getPovs() ?? [0,0]
            )
            
            //print(self.model.control)
            let packet = DriverStationUDPPacket(
                sequenceNumber: self.sequenceNumber,
                commVersion: 0x01,
                control: self.model.control,
                request: self.model.request,
                alliance: self.model.alliance,
                tags: [joystickTag]
            )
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

    init(host: String, port: UInt16, model: DriverStationViewModel, joystickManger: JoystickManager){
        tcpSender = TCPSender(host: host, port: port)
        jm = joystickManger
    }
    private func sendControllerInitPacket() {
        var tags: [TCPTags] = []
        for controller in jm.controllers {
            if controller.extendedGamepad == nil {
                print("Not a gamepad: \(controller.vendorName ?? "Unknown")")
                return
            }
            tags.append(
                    JoystickDescriptor(
                        index: UInt8(controller.playerIndex.rawValue - 1),
                        isXbox: controller.vendorName?.contains("Xbox") == true ? true : false,
                        controllerType: ControllerType.HIDGamepad,
                        name: "\(controller.vendorName ?? "Unknown")",
                        axisCount: UInt8(controller.extendedGamepad?.allAxes.count ?? 0),
                        axisTypes: controller.extendedGamepad != nil ? [AxisType.x, AxisType.y] : [],
                        buttonCount: UInt8(controller.extendedGamepad?.allButtons.count ?? 0),
                        POVCount: UInt8(controller.extendedGamepad?.allDpads.count ?? 0)
                    )
                )
        }
                
        var packet = DriverStationTCPPacket(ID: 0x02, tags: tags)
        
        self.send(data: packet.serialize())
    }
    func send(data: Data) {
        tcpSender.start()
        tcpSender.send(data)
    }
}
