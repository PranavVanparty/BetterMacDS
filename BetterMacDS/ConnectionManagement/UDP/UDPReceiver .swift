//
//  UDPReceiver .swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 1/27/26.
//

import Foundation
import Network

final class  UDPReceiver {
    private let connection: NWConnection
    private let queue = DispatchQueue(label: "BetterMacDS.UDPReceiver.queue")
    
    init(host: String, port: UInt16) {
        let nwHost = NWEndpoint.Host(host)
        let nwPort = NWEndpoint.Port(rawValue: port)!
        connection = NWConnection(host: nwHost, port: nwPort, using: .udp)
    }
    
    func start(onReady: (() -> Void)? = nil) {
        connection.stateUpdateHandler = { newState in
            switch newState {
            case .ready:
                print("UDPReceiver connection ready")
                onReady?()
            case .failed(let error):
                print("UDPReceiver connection failed: \(error)")
                print("UDPReceiver connection failed: \(error)")
            case .waiting(let error):
                print("UDPReceiver connection waiting \(error)")
            default:
                break
            }
        }
        connection.start(queue: queue)
    }
    
    func getData() -> Void {
        // Fix Max length using docs
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1024) { (_data, contentContex, isComplete, error) in
            if !isComplete { return }
            let data = _data!
            print("Recived Data")
            //
            let byte0 = data[0]
            let byte1 = data[1]
            
        }
    }
    
}
