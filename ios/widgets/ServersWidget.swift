import SwiftUI
import UIKit
import WidgetKit
struct ServersEntry: TimelineEntry {
    let date: Date
    let servers: [WidgetCore.Server]
    let boards: [WidgetCore.Board]
    let look: WidgetCore.Look
    static func make() -> ServersEntry { ServersEntry(date: Date(), servers: WidgetCore.servers(), boards: WidgetCore.boards(), look: WidgetCore.look()) }
}
struct ServersProvider: TimelineProvider {
    func placeholder(in context: Context) -> ServersEntry { .make() }
    func getSnapshot(in context: Context, completion: @escaping (ServersEntry) -> Void) { completion(.make()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ServersEntry>) -> Void) { completion(Timeline(entries: [.make()], policy: .after(Date().addingTimeInterval(1800)))) }
}
struct ServersView: View {
    let entry: ServersEntry
    @Environment(\.widgetFamily) private var family
    private var shown: [WidgetCore.Server] { Array(entry.servers.prefix(family == .systemLarge ? 12 : 4)) }
    private func count(_ n: Int) -> String { n > 99 ? "99+" : String(n) }
    private func name(_ s: WidgetCore.Server) -> String { s.name.isEmpty ? WidgetCore.host(s.url) : s.name }
    private func board(_ s: WidgetCore.Server) -> WidgetCore.Board? { entry.boards.first { WidgetCore.same($0.server, s.url) } }
    private func icon(_ s: WidgetCore.Server) -> some View {
        Group {
            if let ui = s.icon.split(separator: ",", maxSplits: 1).last.flatMap({ Data(base64Encoded: String($0)) }).flatMap(UIImage.init(data:)) { Image(uiImage: ui).resizable().scaledToFill() }
            else { Text(String(name(s).prefix(1)).uppercased()).font(.system(size: 18, weight: .bold)).foregroundColor(Color(widget: entry.look.on)).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(widget: entry.look.accent)) }
        }.frame(width: 44, height: 44).clipShape(Circle())
    }
    private func tile(_ s: WidgetCore.Server) -> some View {
        let unread = board(s)?.unread ?? 0, pings = board(s)?.mentions ?? 0, hot = unread > 0 || pings > 0
        return Link(destination: WidgetCore.link(server: s.url, channel: "") ?? URL(string: "haven://widget")!) {
            VStack(spacing: 3) {
                ZStack(alignment: .topTrailing) {
                    icon(s)
                    if hot { Text(pings > 0 ? "@" + count(pings) : count(unread)).font(.system(size: 10, weight: .bold)).foregroundColor(Color(widget: pings > 0 ? entry.look.on : entry.look.text)).padding(.horizontal, 5).padding(.vertical, 1).background(Capsule().fill(Color(widget: pings > 0 ? entry.look.accent : entry.look.muted).opacity(pings > 0 ? 1 : 0.45))).offset(x: 7, y: -3) }
                }
                Text(name(s)).font(.system(size: 11, weight: hot ? .semibold : .regular)).foregroundColor(Color(widget: hot ? entry.look.text : entry.look.muted)).lineLimit(1)
            }.frame(maxWidth: .infinity).accessibilityElement(children: .ignore).accessibilityLabel("\(name(s)), \(unread) unread, \(pings) mentions")
        }
    }
    var body: some View {
        Group {
            if shown.isEmpty { Text("Add a server in Haven to see it here.").font(.system(size: 13)).foregroundColor(Color(widget: entry.look.muted)).multilineTextAlignment(.center) }
            else { LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 4), spacing: 10) { ForEach(shown, id: \.url) { tile($0) } } }
        }.containerBackground(for: .widget) { Color(widget: entry.look.bg) }
    }
}
struct HavenServersWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetCore.serversKind, provider: ServersProvider()) { ServersView(entry: $0) }
            .configurationDisplayName("Haven servers")
            .description("Every saved server with its unread and mention counts. Tap one to open it.")
            .supportedFamilies([.systemMedium, .systemLarge])
    }
}
