import SwiftUI

struct DriverStationView: View {
    @StateObject private var vm = DriverStationViewModel()
    @State private var loop: DriverStationLoop?

    var body: some View {
        VStack(spacing: 16) {
            // Enable/Disable
            Toggle("Enable", isOn: Binding(
                get: { vm.control.contains(.enabled) },
                set: { isOn in
                    var new = vm.control
                    if isOn {
                        new.insert(.enabled)
                    } else {
                        new.remove(.enabled)
                    }
                    vm.control = new
                }
            ))

            // Mode buttons
            HStack {
                Button("Teleop") {
                    var flags = vm.control
                    flags.remove([.autonomous, .test])
                    flags.insert(.teleop) // teleop is 0, but keep for clarity
                    vm.control = flags
                }
                Button("Autonomous") {
                    var flags = vm.control
                    flags.remove([.teleop, .test])
                    flags.insert(.autonomous)
                    vm.control = flags
                }
                Button("Test") {
                    var flags = vm.control
                    flags.remove([.teleop, .autonomous])
                    flags.insert(.test)
                    vm.control = flags
                }
            }
            
        }
        .padding()
    }
}

#Preview {
    DriverStationView()
}
