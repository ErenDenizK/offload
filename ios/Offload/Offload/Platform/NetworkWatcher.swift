import Foundation
import Network

/// Calls back when the network becomes usable, so held words are placed without waiting for the
/// next launch. NWPathMonitor, pathUpdateHandler, start(queue:), cancel() and NWPath.status are
/// confirmed in Apple's Network docs.
final class NetworkWatcher: Sendable {
    private let monitor = NWPathMonitor()

    init(onUsable: @escaping @Sendable () -> Void) {
        monitor.pathUpdateHandler = { path in
            if path.status == .satisfied { onUsable() }
        }
        monitor.start(queue: DispatchQueue(label: "offload.network"))
    }

    deinit { monitor.cancel() }
}
