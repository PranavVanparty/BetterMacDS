//
//  DriverStationLoop.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/20/25.
//
import Foundation

final class DriverStationLoop {
    private let udpSender: UDPSender
    private var timer: DispatchSourceTimer?
    private var sequenceNumber: UInt16 = 0
    private unowned let model: DriverStationViewModel
    
    init(host: String, port: UInt16, model: DriverStationViewModel) {
        self.udpSender = UDPSender(host: host, port: port)
        self.model = model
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
            
            let packet = DriverStationUDPPacket(
                sequenceNumber: self.sequenceNumber,
                commVersion: 0x01,
                control: self.model.control,
                request: self.model.request,
                alliance: self.model.alliance,
                tags: [self.model.joystickTag]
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
    
    init(host: String, port: UInt16, model: DriverStationViewModel){
         tcpSender = TCPSender(host: host, port: port)
    }
    private func sendControllerInitPacket() {
        var packet = DriverStationTCPPacket(ID: 0x02,
                                            tags: [JoystickDescriptor(index: 0,
                                                                      isXbox: false,
                                                                      controllerType: ControllerType.HIDGamepad,
                                                                      name: "PS4Controller",
                                                                      axisCount: 4,
                                                                      axisTypes: [AxisType.x, AxisType.y, AxisType.z],
                                                                      buttonCount: 10,
                                                                      POVCount: 4)])
        self.send(data: packet.serialize())
    }
    func send(data: Data) {
        tcpSender.start()
        tcpSender.send(data)
    }
}
