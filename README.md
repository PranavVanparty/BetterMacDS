# BetterMacDS: Conductor-Based Communication Guide

This document explains how to talk to an FRC roboRIO and the WPILib simulator from macOS using the protocol implemented by [Redrield/Conductor](https://github.com/Redrield/Conductor) (a cross‑platform driver station written in Rust/React and inspired by OpenDS). The focus is on Swift/macOS so it can be wired into this SwiftUI app.

## Prerequisites (macOS + Swift)

- macOS 13 or newer with Xcode 15+ (Swift 5.9+).
- A network interface that can reach the robot (Wi‑Fi or USB‑B tether).
- Team number and mDNS reachability (`roborio-####-frc.local`) or the fallback static targets:
  - Ethernet/Wi‑Fi: `10.TE.AM.2` (replace `TE.AM` with the team number split, e.g. team 254 → `10.02.54.2`).
  - USB: `172.22.11.2`.
- For simulator work: a WPILib desktop robot program running locally (GradleRIO `simulateJava`, `simulateCpp`, or VS Code “Simulate Robot”).

## Communication Overview (what Conductor implements)

- **Control channel (UDP 1110, 50 Hz):** Driver Station → roboRIO frames containing sequence, enable/disable, mode (teleop/autonomous/test), e‑stop, joystick packet data, alliance, and game data. Missing heartbeats automatically disable the robot, so keep the 50 Hz loop running.
- **Status/voltage (UDP response on the same control socket):** roboRIO replies with battery voltage, comms/DS attach flags, and code state. Use this to light the Communications/Robot Code indicators.
- **Console/riolog (TCP 1740):** stream of stdout/stderr from robot code. Conductor shows this in its riolog pane.
- **NetworkTables 4 telemetry (TCP 5810):** robot publishes telemetry here; Conductor and dashboards subscribe for richer data.
- **Simulation hook:** WPILib desktop simulator exposes the same control port on `127.0.0.1`; when a DS sends heartbeats there, the sim reports “DS Connected” and enables just like hardware.

References: Conductor’s `next` branch README for build/runtime details, OpenDS for protocol validation, and WPILib “FRC Driver Station Protocol” notes for bit layout.

## Talking to a Physical Robot (macOS)

1. **Set team number and target:** Resolve `roborio-####-frc.local`; if mDNS is blocked, use `10.TE.AM.2` or `172.22.11.2` over USB.
2. **Create a UDP socket:** bind a local port and send control frames to `<target>:1110` at 50 Hz. Keep a monotonically increasing sequence number; missed acks mean you’re disconnected.
3. **Encode control bits:** disabled vs enabled, autonomous/teleop/test, e‑stop, and any game data. Include joystick axis/buttons to suppress robot warnings.
4. **Listen for status:** read roboRIO replies on the same socket to update voltage, robot code running, and comms flags.
5. **Attach to riolog (optional):** open TCP `target:1740` to stream robot logs into your UI.
6. **Network hygiene:** pin the robot NIC to the top of the macOS Service Order, and disable the macOS firewall prompt for the app binary you build.

## Talking to the Simulator

1. Launch the WPILib simulator locally (e.g., `./gradlew simulateJava` or “Simulate Robot” in VS Code).
2. Point the DS socket at `127.0.0.1:1110`; keep the same 50 Hz control heartbeat.
3. Robot code in sim will respond with status frames; voltage is simulated, but enable/disable and mode bits behave the same as hardware.
4. NetworkTables still runs on `127.0.0.1:5810`; connect a dashboard or NT4 client for telemetry if desired.

## macOS/Swift implementation tips

- Use **Network.framework** (`NWConnection` over UDP) or **SwiftNIO** to build the heartbeat loop; avoid blocking the main SwiftUI thread.
- Run the control loop on a `DispatchSourceTimer` at 20 ms intervals to preserve the required 50 Hz cadence.
- Normalize joystick data before packing; include at least one “virtual” joystick entry so roboRIO code that expects a stick stays quiet (Conductor ships a virtual stick for this reason).
- Treat **loss of status frames** as a disconnect and reflect it in the UI. Automatically drop to Disabled if status is stale.
- When switching to **autonomous/test**, clear teleop-only button states in the next frame to avoid sticky inputs.

## Quick-start file + code snippets (Swift)

Create a client file (from the repo root):
```bash
cd /home/runner/work/BetterMacDS/BetterMacDS
cat > BetterMacDS/DriverStationClient.swift <<'EOF'
import Foundation
import Network

final class DriverStationClient: ObservableObject {
    @Published var isConnected = false
    @Published var codeRunning = false
    @Published var joysticksConnected = false

    private var connection: NWConnection?
    private var timer: DispatchSourceTimer?
    private var seq: UInt16 = 0
    private var targetHost = "10.00.00.02"

    func configure(teamNumber: Int, useUSB: Bool = false, useSim: Bool = false) {
        if useSim { targetHost = "127.0.0.1" }
        else if useUSB { targetHost = "172.22.11.2" }
        else {
            let hi = teamNumber / 100
            let lo = teamNumber % 100
            targetHost = String(format: "10.%02d.%02d.2", hi, lo)
        }
    }

    func start(enabled: Bool, mode: UInt8) {
        let host = NWEndpoint.Host(targetHost)
        let port = NWEndpoint.Port(integerLiteral: 1110)
        connection = NWConnection(host: host, port: port, using: .udp)
        connection?.stateUpdateHandler = { [weak self] state in
            if case .ready = state { self?.isConnected = true }
        }
        connection?.start(queue: .global())

        timer = DispatchSource.makeTimerSource(queue: .global())
        timer?.schedule(deadline: .now(), repeating: .milliseconds(20))
        timer?.setEventHandler { [weak self] in
            guard let self else { return }
            self.seq &+= 1
            var payload = Data()
            payload.append(contentsOf: [
                UInt8(self.seq >> 8), UInt8(self.seq & 0xff), // sequence
                enabled ? 0x04 : 0x00,                         // enable/disable bits (simplified)
                mode                                           // 0=auto,1=teleop,2=test (simplified)
            ])
            self.connection?.send(content: payload, completion: .contentProcessed { _ in })
            self.connection?.receiveMessage { data, _, _, _ in
                guard let data else { return }
                self.codeRunning = !data.isEmpty
            }
        }
        timer?.resume()
    }

    func stop() {
        timer?.cancel()
        connection?.cancel()
        isConnected = false
        codeRunning = false
    }
}
EOF
```

Use it in `ContentView` (minimal wiring):
```swift
@StateObject var ds = DriverStationClient()

var body: some View {
    VStack {
        // existing controls...
        Button("Enable") { ds.start(enabled: true, mode: 1) }
        Button("Disable") { ds.start(enabled: false, mode: 1) }
        ComsComponent(
            isConnected: ds.isConnected,
            codeRunning: ds.codeRunning,
            joysticksConnected: ds.joysticksConnected
        )
    }
    .onAppear { ds.configure(teamNumber: 254) }
    .onDisappear { ds.stop() }
}
```

These snippets create the file, open a UDP socket to the roboRIO/sim, run a 50 Hz heartbeat, and surface status into the existing `ComsComponent`. Extend the payload packing to include joystick data and full protocol bits when integrating for real use.

## Wiring this into BetterMacDS (step-by-step)

1. **Add a comms service:** Create a `DriverStationClient` Swift type that owns the UDP connection, 50 Hz timer, and state (team number, mode, enabled flag, joysticks, game data).
2. **Connect to UI state:** In `ContentView`, call the client when the Enable/Disable buttons or mode picker change (`controlMode` and `robotState`). Use `@StateObject`/`@ObservedObject` to bind connection/robot code/joystick booleans into `ComsComponent`.
3. **Team/target input:** Extend the Config tab to collect team number and USB toggle; pass the resolved IP into `DriverStationClient`.
4. **Status plumbing:** Parse roboRIO replies and update `isConnected`, `codeRunning`, and `joysticksConnected` so the existing `StatusRow` lights change based on real data.
5. **Simulator toggle:** Provide a “Use simulator (localhost)” option that overrides the target IP to `127.0.0.1` and keeps the same control loop.
6. **Optional riolog pane:** Open TCP `target:1740` and stream lines into a SwiftUI `ScrollView` so Mac users see the same logs as Conductor.

Following these steps keeps BetterMacDS aligned with Conductor/OpenDS behavior while remaining fully native to macOS and Swift.
