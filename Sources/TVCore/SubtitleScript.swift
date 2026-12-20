import Foundation

/// Which Chinese script subtitle lines are displayed in.
/// The conversion transforms were removed with the novel reader; the choice is kept so subtitle styles still decode.
public enum NovelScript: String, Codable, Sendable, CaseIterable, Hashable {
    case original, simplified, traditional

    public func convert(_ lines: [String]) -> [String] { lines }
    public func convert(_ text: String) -> String { text }
}
