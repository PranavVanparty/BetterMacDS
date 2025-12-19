import SwiftUI

struct ContentView: View {
    @State private var tab: Tab = .home
    @State public var controlMode: ControlMode = .teleoperated
    @State public var robotState: RobotState = .disabled
    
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
                    .fill(Color.black.opacity(0.9))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack {
                    VStack {
                        ModeComponent(controlMode: $controlMode)
                            .padding(30)
                        Spacer()
                        HStack{
                            ForEach(RobotState.allCases) { state in // Enable/Disable buttons
                                Button(
                                    action: {robotState = state}) {
                                    Spacer()
                                    Text(state.rawValue)
                                        .foregroundStyle(state == .disabled ? .red : .green)
                                        .bold()
                                        .tag(state)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        Spacer()
                                }
                                .background(Color.black)
                                 .frame(width: 100, height: 50, alignment: .center)
                                 .clipShape(RoundedRectangle(cornerRadius: 5))
                            }
                        }
                        Spacer()
                    }
                    VStack {
                        ComsComponent()
                    }
                }
            }
            .padding(4)
        }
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

