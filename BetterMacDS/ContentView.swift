import SwiftUI

struct ContentView: View {
    @StateObject private var vm = DriverStationViewModel()
    
    @State private var tab: Tab = .control
    @State public var controlMode: ControlMode = .teleoperated
    @State public var robotState: RobotState = .disabled
    
    @State public var isSim: Bool = false
    
    @State private var isConnected: Bool = false
    @State private var isBuilt = false
    @State private var joystickConnected = false
    
    @State private var teamNumber: String = ""
    
    @State var driverStationLoop: DriverStationLoop?
    @State var joystickManager: JoystickManager = JoystickManager()
    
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
                switch tab {
                case .control:
                    HStack {
                        Spacer()
                        VStack {
                            Spacer()
                            ModeComponent(controlMode: $controlMode)
                                .padding(30)
                            Spacer()
                            ControlComponent(robotState: $robotState, vm: vm)
                            Spacer()
                        }
                        Spacer()
                        VStack {
                            Spacer()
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
                            Spacer()
                        }
                        Spacer()
                    }
                case .config:
                    EmptyView()
                case .joysticks:
                    EmptyView()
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
        
        // The simulator listens on localhost (127.0.0.1) port 1110
        var host = ""
        
        if isSim {host = "127.0.0.1"; print("changed to sim")}
        else {host = "10.65.0.2"; print("changed to real")}
        
        if driverStationLoop == nil {
            driverStationLoop = DriverStationLoop(
                        host: host,
                        model: vm,
                        jm: joystickManager)
        } else {
            driverStationLoop?.stop()
            driverStationLoop = DriverStationLoop(
                host: host,
                model: vm,
                jm: joystickManager)
        }

        // Start the loop so UDP/TCP connections are actually begun.
        driverStationLoop?.start()
    }
}


#Preview {
    ContentView()
}

enum Tab: String, CaseIterable, Identifiable {
    case control = "Control"
    case config = "Config"
    case joysticks = "Joysticks"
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
