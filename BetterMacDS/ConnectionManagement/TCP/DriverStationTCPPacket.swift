    //
    //  DriverStationTCPPacket.swift
    //  BetterMacDS
    //
    //  Created by Pranav Vanparty on 12/20/25.
    //

    import Foundation
    import SwiftUI

    struct DriverStationTCPPacket {
        var size: UInt16 = 0 // Including ID
        var ID: UInt8
        var tags: [TCPTags] = []
        mutating func serialize() -> Data {
            var contentData = Data()
            // Append
            contentData.append(ID)
            // Append all tags: [tagId, length, payload...]
            for tag in tags {
                let payload = tag.serializePayload()
                contentData.append(tag.id)
                // length fits in UInt16; encode big endian
                var tagLen = UInt16(payload.count).bigEndian
                withUnsafeBytes(of: &tagLen) { contentData.append(contentsOf: $0) }
                contentData.append(contentsOf: payload)
            }
            self.size = UInt16(contentData.count)
            
            var finalData = Data()
            // Append size (UInt16) in big endian
            var beSize = size.bigEndian
            withUnsafeBytes(of: &beSize) { finalData.append(contentsOf: $0) }
            finalData.append(contentsOf: contentData)
            return finalData
        }
    }

    protocol TCPTags {
        var id: UInt8 { get }
        func serializePayload() -> [UInt8]
    }

    extension TCPTags {
        // This function creates the full stream segment: [ID][Length (UInt16)][Payload]
        func serialize() -> [UInt8] {
            let payload = serializePayload()
            let payloadLength = UInt16(payload.count) // The length of the payload

            // Length is Big-Endian (BE)
            var lengthBE = payloadLength.bigEndian
            
            var bytes: [UInt8] = []
            
            // 1. Tag ID (1 byte)
            bytes.append(id)

            // 2. Length (2 bytes, Big-Endian)
            withUnsafeBytes(of: &lengthBE) { bytes.append(contentsOf: $0) }

            // 3. Payload (n bytes)
            bytes.append(contentsOf: payload)

            return bytes
        }
    }

    struct JoystickDescriptor: TCPTags {
        var id: UInt8 = 0x02
        
        var index: UInt8 // The port number (0-5)
        var isXbox: Bool
        var controllerType: ControllerType
        var name: String
        var axisCount: UInt8
        var axisTypes: [AxisType]
        var buttonCount: UInt8
        var POVCount: UInt8
        
        func serializePayload() -> [UInt8] {
            var byte: [UInt8] = []
            
            byte.append(index) // MUST be first byte in payload
            // isXbox flag as a single byte (0 or 1)
            byte.append(isXbox ? 0x01 : 0x00)
            // controller type raw byte
            byte.append(UInt8(bitPattern: controllerType.type))
            // name as UTF-8 bytes, null-terminated for safety
            byte.append(contentsOf: Array(name.utf8))
            byte.append(0x00)
            byte.append(axisCount)
            for axis in axisTypes {
                byte.append(axis.byte)
            }
            // button and POV counts
            byte.append(buttonCount)
            byte.append(POVCount)

            return byte
        }
    }

    struct ControllerType {
        var type: Int8
        
        static let unknown: ControllerType = .init(type: -1)
        static let HIDGamepad: ControllerType = .init(type: 21)
        static let HIDDriving: ControllerType = .init(type: 22)
        static let HIDFlight: ControllerType = .init(type: 23)
        static let HID1stPerson: ControllerType = .init(type: 24)
        
    //    Num Type
    //    -1 Unknown
    //    0 XInput Unknown  !!!! xInput = Windows only
    //    1 XInput Gamepad
    //    2 XInput Wheel
    //    3 XInput Arcade
    //    4 XInput Flight Stick
    //    5 XInput Dance Pad
    //    6 XInput Guitar
    //    7 XInput Guitar 2
    //    8 XInput Drum Kit
    //    11 XInput Guitar 3
    //    19 XINput Arcade Pad
    //    20 HID Joystick
    //    21 HID Gamepad
    //    22 HID Driving
    //    23 HID Flight
    //    24 HID 1st Person
    }

    struct AxisType {
        var byte: UInt8
        
        static let x: AxisType = .init(byte: 0)
        static let y: AxisType = .init(byte: 1)
        static let z: AxisType = .init(byte: 2)
        static let twist: AxisType = .init(byte: 3)
        static let throttle: AxisType = .init(byte: 4)
    }
