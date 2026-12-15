import Foundation

public struct ListeningPort: Equatable, Hashable, Identifiable {
    public let pid: Int
    public let command: String
    public let port: Int
    public var id: String { "\(pid)-\(port)" }

    public init(pid: Int, command: String, port: Int) {
        self.pid = pid
        self.command = command
        self.port = port
    }
}

/// Reads the output of `lsof -nP -iTCP -sTCP:LISTEN -F pcn`.
public enum PortParser {
    public static func parse(_ output: String) -> [ListeningPort] {
        var result: [ListeningPort] = []
        var seen = Set<String>()
        var pid = 0
        var command = ""
        for line in output.split(separator: "\n") {
            guard let field = line.first else { continue }
            let value = String(line.dropFirst())
            switch field {
            case "p":
                pid = Int(value) ?? 0
                command = ""
            case "c":
                command = value
            case "n":
                guard let colon = value.lastIndex(of: ":"),
                      let port = Int(value[value.index(after: colon)...]) else { continue }
                let entry = ListeningPort(pid: pid, command: command, port: port)
                if seen.insert(entry.id).inserted { result.append(entry) }
            default:
                break
            }
        }
        return result.sorted { ($0.port, $0.pid) < ($1.port, $1.pid) }
    }
}
