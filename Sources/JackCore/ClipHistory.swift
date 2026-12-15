import Foundation

/// Most-recent-first list of copied text, without duplicates.
public struct ClipHistory: Equatable {
    public private(set) var items: [String]
    public let limit: Int

    public init(limit: Int = 30, items: [String] = []) {
        self.limit = max(1, limit)
        self.items = Array(items.prefix(max(1, limit)))
    }

    public mutating func add(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        items.removeAll { $0 == text }
        items.insert(text, at: 0)
        if items.count > limit { items.removeLast(items.count - limit) }
    }

    public mutating func remove(_ text: String) {
        items.removeAll { $0 == text }
    }

    public mutating func clear() {
        items.removeAll()
    }
}
