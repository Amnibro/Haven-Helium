import Foundation
enum WidgetCore {
    static let group = "group.com.amniscient.haven"
    static let kind = "HavenUnread"
    static let serversKind = "HavenServers"
    static let boardPrefix = "widget_board|"
    static let serversKey = "widget_servers"
    static let lookKey = "widget_look"
    static let shown = 3
    struct Row: Codable, Equatable { var code: String; var name: String; var dm: Bool; var unread: Int; var mentions: Int }
    struct Board: Codable, Equatable { var server: String; var name: String; var unread: Int; var mentions: Int; var rows: [Row] }
    struct Line: Equatable { let server: String; let serverName: String; let row: Row }
    struct Summary: Equatable { let server: String; let name: String; let unread: Int; let mentions: Int; let lines: [Line]; let known: Bool }
    struct Server: Codable, Equatable { var url: String; var name: String; var icon: String }
    struct Look: Codable, Equatable { var bg: UInt32; var text: UInt32; var muted: UInt32; var accent: UInt32; var on: UInt32 }
    static let haven = Look(bg: 0x1E2035, text: 0xE2E4F0, muted: 0x9498B3, accent: 0x7C5CFC, on: 0xFFFFFF)
    static var defaults: UserDefaults? { UserDefaults(suiteName: group) }
    static func lt(_ a: String, _ b: String) -> Bool { a.utf16.lexicographicallyPrecedes(b.utf16) }
    static func host(_ url: String) -> String {
        let t = url.trimmingCharacters(in: .whitespaces)
        let rest = t.range(of: "://").map { String(t[$0.upperBound...]) } ?? t
        var h = rest.lowercased()
        while h.hasSuffix("/") { h.removeLast() }
        return String(h.prefix { $0 != "/" })
    }
    static func same(_ a: String, _ b: String) -> Bool { !a.isEmpty && host(a) == host(b) && a.lowercased().hasPrefix("https") == b.lowercased().hasPrefix("https") }
    static func before(_ a: Row, _ b: Row) -> Bool {
        (a.mentions > 0) != (b.mentions > 0) ? a.mentions > 0 : a.mentions != b.mentions ? a.mentions > b.mentions : a.unread != b.unread ? a.unread > b.unread : a.name.lowercased() != b.name.lowercased() ? lt(a.name.lowercased(), b.name.lowercased()) : lt(a.code, b.code)
    }
    static func summary(_ boards: [Board], pick: String?) -> Summary {
        let one = !(pick ?? "").isEmpty
        let sel = boards.filter { !one || same($0.server, pick ?? "") }
        let lines = sel.flatMap { b in b.rows.map { Line(server: b.server, serverName: b.name, row: $0) } }.sorted { a, b in before(a.row, b.row) || (!before(b.row, a.row) && lt(a.server, b.server)) }
        return Summary(server: one ? pick ?? "" : "", name: one ? sel.first?.name ?? "" : "", unread: sel.reduce(0) { $0 + $1.unread }, mentions: sel.reduce(0) { $0 + $1.mentions }, lines: Array(lines.prefix(shown)), known: !sel.isEmpty)
    }
    static func decode<T: Decodable>(_ raw: String?) -> T? { raw.flatMap { $0.data(using: .utf8) }.flatMap { try? JSONDecoder().decode(T.self, from: $0) } }
    static func encode<T: Encodable>(_ v: T) -> String? { (try? JSONEncoder().encode(v)).flatMap { String(data: $0, encoding: .utf8) } }
    static func servers() -> [Server] { decode(defaults?.string(forKey: serversKey)) ?? [] }
    static func look() -> Look { decode(defaults?.string(forKey: lookKey)) ?? haven }
    static func boards() -> [Board] {
        let live = servers()
        return (defaults?.dictionaryRepresentation() ?? [:]).filter { $0.key.hasPrefix(boardPrefix) }.compactMap { decode($0.value as? String) as Board? }.filter { b in live.isEmpty || live.contains { same($0.url, b.server) } }
    }
    static func link(server: String, channel: String) -> URL? {
        var c = URLComponents()
        c.scheme = "haven"
        c.host = "widget"
        c.queryItems = [server.isEmpty ? nil : URLQueryItem(name: "server", value: server), channel.isEmpty ? nil : URLQueryItem(name: "channel", value: channel)].compactMap { $0 }
        return c.url
    }
    static func target(_ url: URL) -> (server: String, channel: String)? {
        guard url.scheme == "haven", url.host == "widget" else { return nil }
        let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return (q.first { $0.name == "server" }?.value ?? "", q.first { $0.name == "channel" }?.value ?? "")
    }
}
