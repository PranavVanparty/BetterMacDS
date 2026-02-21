//
//  UDPTypes.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/20/25.
//

import Foundation

struct DriverStationUDPPacket {
    var sequenceNumber: UInt16 = 0
    var commVersion: UInt8 = 0x01
    var control: ControlFlags
    var request: RequestFlags
    var alliance: Alliance
    var tags: [UDPPacketTag] = []
    
    func serializeHeader() -> Data {
        var data = Data() // Just a spot in memory to collect data
        
        //Sequence Num
        var seqBE = sequenceNumber.bigEndian // BigEndian just mean the important values are in the begenning of the int
        withUnsafeBytes(of: &seqBE) {
            bytes in
            data.append(contentsOf: bytes)
        }
        
        data.append(commVersion)
        data.append(control.rawValue)
        data.append(request.rawValue)
        data.append(alliance.rawValue)
        
        return data
    }
    
    func serialize() -> Data {
        var data = serializeHeader()
        for tag in tags {
            data.append(contentsOf: tag.serializeWithHeader())
        }
        return data
    }
}

struct ControlFlags: OptionSet {
    var rawValue: UInt8

    // Mode bits: teleop = 00 (no bits), test = 01, auto = 10
    static let teleop     = ControlFlags([])          // purely for readability - 00
    static let test       = ControlFlags(rawValue: 1 << 0)
    static let autonomous = ControlFlags(rawValue: 1 << 1)

    static let enabled     = ControlFlags(rawValue: 1 << 2)
    static let fmsAttached = ControlFlags(rawValue: 1 << 3)
    static let eStop       = ControlFlags(rawValue: 1 << 7)

    // Note: no `.disabled`; disabled == !contains(.enabled)
    
    init(rawValue: UInt8) {
        self.rawValue = rawValue
    }
}

struct RequestFlags: OptionSet {
    let rawValue: UInt8
    
    static let rebootRio = RequestFlags(rawValue: 1 << 3)
    static let restartCode = RequestFlags(rawValue: 1 << 2)
    
    init(rawValue: UInt8) {
        self.rawValue = rawValue
    }
    func nothting() {
        
    }
}

struct Alliance {
    var rawValue: UInt8
    enum Color {
        case red, blue
    }
    var color: Color {
        return rawValue < 3 ? .red : .blue
    }
    var station: Int {
        return Int(rawValue % 3)+1
    }
    init(rawValue: UInt8) {
        self.rawValue = rawValue
    }
    init(color: Color, station: Int) {
        precondition(1...3 ~= station, "Station must be 1, 2, or 3")
        switch color {
        case .red:
            self.rawValue = UInt8(station - 1)          // 0,1,2
        case .blue:
            self.rawValue = UInt8(3 + (station - 1))    // 3,4,5
        }
    }
}
// Tags to be Sent
protocol UDPPacketTag {
    var id: UInt8 { get }
    func serialize() -> [UInt8] // Convert the data to raw bytes
}

extension UDPPacketTag {
    // Serialize the full on-wire tag: [Size][ID][Data...]
    func serializeWithHeader() -> [UInt8] {
        let data = serialize()
        // Size is number of bytes following this field.
        // Here that is 1 byte for ID + data.count bytes of payload.
        let size = UInt8(1 + data.count)

        var result: [UInt8] = []
        result.append(size)    // Size
        result.append(id)      // ID
        result.append(contentsOf: data) // Data
        return result
    }
}

struct JoystickTag: UDPPacketTag {
    var id: UInt8 = 0x0c
    var axes: [Int8]
    var buttonsBitMask: UInt64
    var povs: [Int16]
    var buttonCount: UInt8
    
    func serialize() -> [UInt8] {
        var bytes: [UInt8] = []
        
        // Axis count
        let axisCount = UInt8(axes.count)
        bytes.append(axisCount)
        
        // Axes (n * int8)
        // Each Int8 becomes one UInt8 via bitPattern. Basically UInt8 can't handle a negaitive number whereas int8
        // can be negative so we need to tell swift to make the Int8 into a Uint8 with the smae pattern or sequesnce of numbers
        for axis in axes {
            bytes.append(UInt8(bitPattern: axis))
        }
        
        // Button Count (uint8)
        // We'll infer count from how many bits in buttonsBitMask we care about.
        // For now, assume "buttonCount" is the highest button index you're using.
        //buttonCount = maxButtonIndex(from: buttonsBitMask)
        
        let normalizedButtonCount = max(buttonCount, maxButtonIndex(from: buttonsBitMask))
        let safeButtonCount = UInt8(min(64, Int(normalizedButtonCount)))
        bytes.append(safeButtonCount)
            
            // Buttons (packed bits, LSB 0)
        var buttonBytes = packButtons(mask: buttonsBitMask, buttonCount: safeButtonCount) // chnage back to let if yuou remove reverse
        buttonBytes.reverse() // Remove this it breaks everything. Changing from LSB - first to MSB - first
        bytes.append(contentsOf: buttonBytes)
        
        // 5. POV Count (uint8)
        let povCount = UInt8(povs.count)
        bytes.append(povCount)

        // 6. POVs (2 * n int16, big-endian)
        for pov in povs {
            var be = pov.bigEndian
            withUnsafeBytes(of: &be) { rawBuf in
                bytes.append(contentsOf: rawBuf)
            }
        }
        
        return bytes
    }
    
    
    // Determine how many buttons this mask represents (highest set bit index).
    // For example, mask with bits 0..9 set → buttonCount = 10.
    private func maxButtonIndex(from mask: UInt64) -> UInt8 {
        if mask == 0 { return 0 }

        // Find index of highest 1-bit (0-based), then +1 gives count.
        var tmp = mask
        var index: UInt8 = 0
        while tmp != 0 {
            index += 1
            tmp >>= 1
        }
        return index
    }
    
    // Pack button bits into bytes, LSB-first, with the size rule from the spec.
    private func packButtons(mask: UInt64, buttonCount: UInt8) -> [UInt8] {
        let count = Int(buttonCount)
        if count == 0 { return [] }

        // Number of bytes = count / 8 + 1
        // figures how to represent a number of buttons in bytes which are 8 zeros or ones.
        // if count = 5 buttons then 5/8 (which is 0 due to int division) 0+1 = 1 byte
        let byteCount = (count + 7) / 8

        var result = [UInt8](repeating: 0, count: byteCount)

        // Copy bits 0..<buttonCount from mask into result (LSB 0)
        var tmpMask = mask
        for bitIndex in 0..<count {
            let byteIndex = bitIndex / 8 // tells you which byte (ie set of 8) you are in
            let bitInByte = bitIndex % 8 // tells you which bit in the set of 8 you are in

            if (tmpMask & 1) != 0 { // checks if the current button is pressed
                result[byteIndex] |= UInt8(1 << bitInByte) // Shifts by the spot of the button and merges it
            }

            tmpMask >>= 1 // moves the temp mask down to be the next one checked
        }

        return result
    }
}

struct CountdownTag: UDPPacketTag {
    var id: UInt8 = 0x07
    
    var seconds: Float
    
    func serialize() -> [UInt8] {
        var bytes: [UInt8] = []
        
        var raw = seconds.bitPattern.bigEndian //UINT32
        withUnsafeBytes(of: &raw) {rawbuff in
            bytes.append(contentsOf: rawbuff)
        }
        return bytes
    }
}

struct DateTag: UDPPacketTag {
    let id: UInt8 = 0x0f

    var microseconds: UInt32   // microsecond part of current second
    var second: UInt8          // 0-59
    var minute: UInt8          // 0-59
    var hourUTC: UInt8         // 0-23, UTC
    var day: UInt8             // 1-31
    var monthZeroBased: UInt8  // 0 = January, 1 = February, ...
    var yearSince1900: UInt8   // e.g. 2025 -> 125

    func serialize() -> [UInt8] {
        var bytes: [UInt8] = []

        // Microseconds (uint32, big-endian)
        var usecBE = microseconds.bigEndian
        withUnsafeBytes(of: &usecBE) { rawBuf in
            bytes.append(contentsOf: rawBuf)
        }

        // Second, Minute, Hour, Day, Month (all uint8)
        bytes.append(second)
        bytes.append(minute)
        bytes.append(hourUTC)
        bytes.append(day)
        bytes.append(monthZeroBased)

        // Year (uint8, offset by 1900)
        bytes.append(yearSince1900)

        return bytes
    }
}

extension DateTag {
    // Convenience initializer from Foundation.Date and TimeZone
    init(date: Date, timeZone: TimeZone = TimeZone(secondsFromGMT: 0)!) {
        let cal = Calendar(identifier: .gregorian)
        let comps = cal.dateComponents(in: timeZone, from: date)
        
        // Seconds + microseconds
        let secondsDouble = date.timeIntervalSince1970
        let fractional = secondsDouble - floor(secondsDouble)
        let usec = UInt32(fractional * 1_000_000.0)
        
        let year = (comps.year ?? 1900)
        let month1Based = (comps.month ?? 1)   // 1 = January
        let day = UInt8(comps.day ?? 1)
        let hour = UInt8(comps.hour ?? 0)
        let minute = UInt8(comps.minute ?? 0)
        let second = UInt8(comps.second ?? 0)
        
        self.init(
            microseconds: usec,
            second: second,
            minute: minute,
            hourUTC: hour,
            day: day,
            monthZeroBased: UInt8(month1Based - 1),         // 0-based per spec
            yearSince1900: UInt8(year - 1900)               // offset per spec
        )
    }
}

struct TimezoneTag: UDPPacketTag {
    let id: UInt8 = 0x10
    
    // e.g. "America/New_York"
    var identifier: String
    
    func serialize() -> [UInt8] {
        // If the doc doesn’t require null-termination, we just send UTF-8 bytes
        Array(identifier.utf8)
    }
}

// UDP Tags that will be received
protocol UDPPackedTag {
    var seqNum: UInt16 { get }
    var comVer: UInt8 { get }
}

//Basically an echo if everything is operating properly
struct Status: UDPPackedTag {
    var seqNum: UInt16 = 0
    let comVer: UInt8 = 0x01
    var status: [Status] = []
    
    typealias T = Bool
    
    init(seqNum: UInt16, byte: UInt8) {
        self.seqNum = seqNum
        for i in (0...6) {
            let isPresent: Bool = (byte >> i) & 1 != 0
            if isPresent {
                if i == 0 {
                    status.append(.ESTOP)
                }
                if i == 3 {
                    status.append(.BROWNOUT)
                }
                if i == 4 {
                    status.append(.CODEINIT)
                }
                if i == 5 {
                    status.append(.ENABLED)
                }
                if i == 6 {
                    if (byte >> (i+1)) & 1 != 0 {
                        status.append(.AUTO)
                    } else {
                        status.append(.TEST)
                    }
                }
            } else {
                if i == 4 {
                    status.append(.CODERUNNING)
                }
                if i == 6 {
                    status.append(.TELOP)
                }
            }
        }
    }
    // I know some enums are duplicates but I don't want to mess with it rn lol
    enum Status {
        case ESTOP
        case BROWNOUT
        case CODERUNNING
        case CODEINIT
        case ENABLED
        case TELOP
        case TEST
        case AUTO
    }
}







