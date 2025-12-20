//
//  UDPSender.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/20/25.
//
import Network
import Foundation


final class UDPSender {
    private let connection: NWConnection
    private let qeune = DispatchQueue(label: "BetterMacDS.UDPSender") // all network events state changes, connection failures, etc
    
    init(host: String, port: UInt16){
        let nwhost = NWEndpoint.Host(host)
        let nwport = NWEndpoint.Port(rawValue: port)!
        connection = NWConnection(host: nwhost, port: nwport, using: .udp)
    }
    
    func start() {
        connection.stateUpdateHandler = { newState in // handles all the states the connection can be in
            switch newState {
            case .ready:
                print("UDP connection ready")
            case .failed(let error):
                print("UDP connection failed: \(error)")
            case .waiting(let error):
                print("UDP connection waiting \(error)")
            default:
                break
            }
        }
        connection.start(queue: qeune)
    }
    
    func send(_ data: Data) {
        // idempotent just means it labels this as complement as soon as its sent and doesn't wait for feedback
        connection.send(content: data, completion: .idempotent)
    }
    
    func stop() {
        connection.cancel()
    }
    
}

final class DriverStationLoop {
    private let sender: UDPSender
    private var timer: DispatchSourceTimer?
    private var sequenceNumber: UInt16 = 0
    private unowned let model: DriverStationViewModel
    
    init(host: String, port: UInt16, model: DriverStationViewModel) {
        self.sender = UDPSender(host: host, port: port)
        self.model = model
       }
    
    func start() {
        sender.start()
        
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
                tags: [self.model.joystickTag] // Append the date and timezone later
            )
            let data = packet.serialize()
            self.sender.send(data)
        }
        self.timer = timer
        timer.resume()
    }
    
    func stop() {
        timer?.cancel()
        timer = nil
        sender.stop()
    }
}
