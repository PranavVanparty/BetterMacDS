//
//  TCPSender.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/20/25.
//

import Network
import Foundation

final class TCPSender {
    private let connection: NWConnection
    private let queue = DispatchQueue(label: "BetterMacDS.TCPSender") // all network events, state changes, connection failures, etc
    
    init(host: String, port: UInt16){
        let nwhost = NWEndpoint.Host(host)
        let nwport = NWEndpoint.Port(rawValue: port)!
        connection = NWConnection(host: nwhost, port: nwport, using: .tcp)
    }
    
    func start(onReady: (() -> Void)? = nil) {
        connection.stateUpdateHandler = { newState in // handles all the states the connection can be in
            switch newState {
            case .ready:
                print("TCP connection ready")
                onReady?()
            case .failed(let error):
                print("TCP connection failed: \(error)")
            case .waiting(let error):
                print("TCP connection waiting \(error)")
            default:
                break
            }
        }
        connection.start(queue: queue)
    }
    
    func send(_ data: Data) {
        connection.send(content: data, completion: .contentProcessed { [weak self] error in
            if let error = error {
                print("TCP send error: \(error)")
                // Optionally cancel on fatal errors
                self?.connection.cancel()
            } else {
                // Successfully processed the content by the transport stack
            }
        })
    }
    
    func receive() -> Data? {
        connection
            .receive(minimumIncompleteLength: 2, maximumLength: 3) {
                (data, context: NWConnection.ContentContext?, isComplete ,error)  in
                if let data = data {
                    
                }
            }
        
        return nil
    }
    
    func stop() {
        connection.cancel()
    }
}


