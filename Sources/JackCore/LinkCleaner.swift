import Foundation

/// Removes tracking parameters from web links.
public enum LinkCleaner {
    static let exactNames: Set<String> = [
        "fbclid", "gclid", "dclid", "gbraid", "wbraid", "msclkid", "mc_cid", "mc_eid",
        "igshid", "yclid", "twclid", "ttclid", "li_fat_id", "_hsenc", "_hsmi", "mkt_tok",
        "oly_anon_id", "oly_enc_id", "vero_id", "s_cid", "ref_src", "ref_url",
    ]
    static let prefixes = ["utm_", "pk_", "hsa_"]

    public static func isTracking(_ name: String) -> Bool {
        let lower = name.lowercased()
        return exactNames.contains(lower) || prefixes.contains { lower.hasPrefix($0) }
    }

    /// Returns the cleaned link, or nil when the text is not a single web link
    /// or has nothing to remove.
    public static func clean(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        guard lower.hasPrefix("http://") || lower.hasPrefix("https://") else { return nil }
        guard !trimmed.contains(" "), !trimmed.contains("\n") else { return nil }
        guard var parts = URLComponents(string: trimmed), let items = parts.queryItems else { return nil }
        let kept = items.filter { !isTracking($0.name) }
        guard kept.count != items.count else { return nil }
        parts.queryItems = kept.isEmpty ? nil : kept
        return parts.string
    }
}
