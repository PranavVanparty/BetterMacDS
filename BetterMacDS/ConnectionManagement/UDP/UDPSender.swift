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
    
    func start(onReady: (() -> Void)? = nil) {
        connection.stateUpdateHandler = { newState in // handles all the states the connection can be in
            switch newState {
            case .ready:
                print("UDP connection ready")
                onReady?()
            case .failed(let error):
                print("UDP connection failed: \(error)")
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
