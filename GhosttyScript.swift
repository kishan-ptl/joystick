import Foundation

enum GhosttyScript {
    static let focusedSurface = """
        with timeout of 2 seconds
            tell application "Ghostty" to get id of focused terminal of selected tab of front window
        end timeout
        """
    static let liveSurfaces = """
        with timeout of 2 seconds
            tell application "Ghostty" to get id of every terminal of every window
        end timeout
        """

    private static let queue = DispatchQueue(label: "joystick.ghostty-script", qos: .utility)
    nonisolated(unsafe) private static var compiled: [String: NSAppleScript] = [:]

    static func run(_ source: String) -> String? {
        queue.sync {
            let script: NSAppleScript
            if let cached = compiled[source] {
                script = cached
            } else {
                guard let fresh = NSAppleScript(source: source), fresh.compileAndReturnError(nil) else { return nil }
                compiled[source] = fresh
                script = fresh
            }
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            guard error == nil else { return nil }
            return flatten(result).joined(separator: ", ")
        }
    }

    private static func flatten(_ descriptor: NSAppleEventDescriptor) -> [String] {
        guard descriptor.descriptorType == typeAEList else {
            return descriptor.stringValue.map { [$0] } ?? []
        }
        guard descriptor.numberOfItems > 0 else { return [] }
        return (1...descriptor.numberOfItems).flatMap { index in
            descriptor.atIndex(index).map(flatten) ?? []
        }
    }
}
