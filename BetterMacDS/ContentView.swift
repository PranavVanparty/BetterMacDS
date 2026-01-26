import SwiftUI

struct ContentView: View {
    @StateObject private var vm = DriverStationViewModel()
    @State private var loop: DriverStationLoop?
    
    @State private var tab: Tab = .home
    @State public var controlMode: ControlMode = .teleoperated
    @State public var robotState: RobotState = .disabled
    
    @State public var isSim: Bool = true
    
    var body: some View {
        VStack(spacing: 12) {
            Picker("", selection: $tab) {
                ForEach(Tab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack {
                    VStack {
                        ModeComponent(controlMode: $controlMode)
                            .padding(30)
                        Spacer()
                        ControlComponent(robotState: $robotState, vm: vm)
                        Spacer()
                    }
                    VStack {
                        Toggle(isOn: $isSim) {
                            Text("Sim")
                        }.padding(10).tint(.white).background(.black.opacity(0.7)).overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(.white.opacity(0.6), lineWidth: 2)
                        )
                        .onTapGesture {_ in
                            setupAndStartLoop()
                        }
                        ComsComponent().overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(.white.opacity(0.6), lineWidth: 2)
                        )
                    }
                }
            }
            .padding(4)
        }
        .onAppear{
            print("onAppear")
            setupAndStartLoop()
        }
        .onChange(of: controlMode) { oldMode, newMode in
            // Clear existing mode flags
            switch oldMode {
            case .autonomous:
                print("Removed Auto")
                vm.control.remove(.autonomous)
            case .teleoperated:
                print("Removed Telop")
                vm.control.remove(.teleop)
            case .test:
                print("Removed test")
                vm.control.remove(.test)
            }
            
            // Set the new mode flag
            switch newMode {
            case .autonomous:
                print("Added Auto")
                vm.control.insert(.autonomous)
            case .teleoperated:
                print("Added Telop")
                vm.control.insert(.teleop)
            case .test:
                print("Added test")
                vm.control.insert(.test)
            }
        }
        .onChange(of: robotState) { oldMode, newMode in
            // Always clear the enabled bit first
            vm.control.remove(.enabled)

            // Re-apply only if enabled was chosen
            switch newMode {
            case .enabled:
                vm.control.insert(.enabled)
            case .disabled:
                break // disabled == no .enabled bit
            }
        }
        .onChange(of: isSim) {
            setupAndStartLoop()
        }
    }

    func setupAndStartLoop() {
        // Ensure we only start the loop once
        print("hi")
        guard loop == nil else { return }

        // The simulator listens on localhost (127.0.0.1) port 1110
        var host = "127.0.0.1"
        if !isSim {host = "10.65.00.2"; print("changed to real")}
        
        let port: UInt16 = 1110

        let driverStationLoop = DriverStationLoop(
            host: host,
            port: port,
            model: vm,
            jm: JoystickManager())
        driverStationLoop.start()
        self.loop = driverStationLoop
        print("DriverStationLoop started for WPILib simulator.")
    }
}


#Preview {
    ContentView()
}

enum Tab: String, CaseIterable, Identifiable {
    case home = "Control"
    case explore = "Config"
    case profile = "Joysticks"
    var id: String { rawValue }
}

enum ControlMode: String, CaseIterable, Identifiable {
    case autonomous = "Autonomous"
    case teleoperated = "Teleoperated"
    case test = "Test"
    var id: String { rawValue }
}

enum RobotState: String, CaseIterable, Identifiable {
    case enabled = "Enabled"
    case disabled = "Disabled"
    var id: String { rawValue }
}

//
//
//// Testing packet
//func temp() -> Void {
//    let joystick = JoystickTag(
//        axes: [0, 127],
//        buttonsBitMask: 0b0000_0111,
//        povs: [Int16(-1)]
//    )
//
//    let countdown = CountdownTag(seconds: 135.0)
//
//    let now = Date()
//    let cal = Calendar(identifier: .gregorian)
//    let comps = cal.dateComponents(in: TimeZone(secondsFromGMT: 0)!, from: now)
//
//    let dateTag = DateTag(
//        microseconds: 0, // you can compute from now.timeIntervalSince1970 if you want
//        second: UInt8(comps.second ?? 0),
//        minute: UInt8(comps.minute ?? 0),
//        hourUTC: UInt8(comps.hour ?? 0),
//        day: UInt8(comps.day ?? 1),
//        monthZeroBased: UInt8(comps.month ?? 1),
//        yearSince1900: UInt8((comps.year ?? 1970) - 1900)
//    )
//
//    let tz = TimezoneTag(identifier: TimeZone.current.identifier)
//
//    let packet = DriverStationUDPPacket(
//        sequenceNumber: 1,
//        commVersion: 0x01,
//        control: [.teleop, .enabled],
//        request: ,
//        alliance: Alliance(color: .red, station: 1),
//        tags: [joystick, countdown, dateTag, tz]
//    )
//
//    let data = packet.serialize()
//    print(data as NSData)
//}

