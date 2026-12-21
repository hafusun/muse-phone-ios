import Foundation
import UIKit

/// Muse Phone does not create its own VPN configuration (that needs a
/// packet-tunnel extension, which cannot run inside LiveContainer).
/// Instead it relies on the external LocalDevVPN app: once connected,
/// this iPhone's developer services are reachable at 10.7.0.1 through
/// the loopback tunnel, and the tunnel interface carries a 10.7.x.x
/// address we can detect.
enum LocalDevVPN {
    static let deviceAddress = "10.7.0.1"
    static let callbackScheme = "musephone"

    /// True when a utun interface holds a 10.7.0.0/16 address, which is
    /// how LocalDevVPN presents its loopback tunnel.
    static var isActive: Bool {
        var interfaces: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&interfaces) == 0, let first = interfaces else { return false }
        defer { freeifaddrs(interfaces) }
        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let current = cursor {
            defer { cursor = current.pointee.ifa_next }
            guard let address = current.pointee.ifa_addr,
                  address.pointee.sa_family == UInt8(AF_INET) else { continue }
            let name = String(cString: current.pointee.ifa_name)
            guard name.hasPrefix("utun") else { continue }
            let ip = address.withMemoryRebound(to: sockaddr_in.self, capacity: 1) {
                UInt32(bigEndian: $0.pointee.sin_addr.s_addr)
            }
            // 10.7.0.0/16
            if ip >> 16 == 0x0A07 { return true }
        }
        return false
    }

    /// Whether the LocalDevVPN app appears to be installed.
    @MainActor static var isInstalled: Bool {
        guard let url = URL(string: "localdevvpn://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    /// Ask LocalDevVPN to connect, then return here via the callback
    /// scheme. Returns false when the app could not be opened, so the
    /// caller can fall back to manual instructions.
    @MainActor static func openEnable() async -> Bool {
        guard let url = URL(string: "localdevvpn://enable?scheme=\(callbackScheme)") else { return false }
        return await UIApplication.shared.open(url, options: [:])
    }
}
