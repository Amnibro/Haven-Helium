import AppIntents
import SwiftUI
import WidgetKit
struct HavenEntry: TimelineEntry {
    let date: Date
    let summary: WidgetCore.Summary
    let look: WidgetCore.Look
    let servers: [WidgetCore.Server]
    static func make(pick: String?) -> HavenEntry { HavenEntry(date: Date(), summary: WidgetCore.summary(WidgetCore.boards(), pick: pick), look: WidgetCore.look(), servers: WidgetCore.servers()) }
    static func timeline(pick: String?) -> Timeline<HavenEntry> { Timeline(entries: [make(pick: pick)], policy: .after(Date().addingTimeInterval(1800))) }
}
struct HavenEntryView: View {
    let entry: HavenEntry
    @Environment(\.widgetFamily) private var family
    private func count(_ n: Int) -> String { n > 99 ? "99+" : String(n) }
    private var title: String { entry.summary.server.isEmpty ? "Haven" : entry.servers.first { WidgetCore.same($0.url, entry.summary.server) }.map { $0.name.isEmpty ? WidgetCore.host($0.url) : $0.name } ?? WidgetCore.host(entry.summary.server) }
    @ViewBuilder private var lock: some View {
        switch family {
        case .accessoryCircular: ZStack { AccessoryWidgetBackground(); VStack(spacing: 0) { Image(systemName: entry.summary.mentions > 0 ? "at" : "bubble.left.fill").font(.system(size: 11, weight: .bold)); Text(count(entry.summary.mentions > 0 ? entry.summary.mentions : entry.summary.unread)).font(.system(size: 17, weight: .bold)).minimumScaleFactor(0.5) } }
        case .accessoryInline: Text("\(title) \(count(entry.summary.unread)) unread" + (entry.summary.mentions > 0 ? " @\(count(entry.summary.mentions))" : ""))
        default: VStack(alignment: .leading, spacing: 1) { Text(title).font(.headline).lineLimit(1); Text("\(count(entry.summary.unread)) unread").font(.system(size: 13)); if entry.summary.mentions > 0 { Text("\(count(entry.summary.mentions)) mentions").font(.system(size: 13, weight: .bold)) } }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    var body: some View {
        if [.accessoryCircular, .accessoryRectangular, .accessoryInline].contains(family) { lock.widgetURL(WidgetCore.link(server: entry.summary.server, channel: "")).containerBackground(for: .widget) { Color.clear } }
        else {
            HavenWidgetCard(summary: entry.summary, look: entry.look, servers: entry.servers, medium: family != .systemSmall)
                .widgetURL(WidgetCore.link(server: entry.summary.server, channel: ""))
                .containerBackground(for: .widget) { Color(widget: entry.look.bg) }
        }
    }
}
struct ServerChoice: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Server")
    static let defaultQuery = ServerChoiceQuery()
    static let all = ServerChoice(id: "", name: "All servers")
    var id: String
    var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}
struct ServerChoiceQuery: EntityQuery {
    private func choices() -> [ServerChoice] { [ServerChoice.all] + WidgetCore.servers().map { ServerChoice(id: $0.url, name: $0.name.isEmpty ? WidgetCore.host($0.url) : $0.name) } }
    func entities(for identifiers: [String]) async throws -> [ServerChoice] { choices().filter { identifiers.contains($0.id) } }
    func suggestedEntities() async throws -> [ServerChoice] { choices() }
    func defaultResult() async -> ServerChoice? { .all }
}
struct PickServerIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Server"
    static let description = IntentDescription("Unread counts for one server or all of them.")
    @Parameter(title: "Server") var server: ServerChoice?
}
struct ConfigProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> HavenEntry { .make(pick: nil) }
    func snapshot(for configuration: PickServerIntent, in context: Context) async -> HavenEntry { .make(pick: configuration.server?.id) }
    func timeline(for configuration: PickServerIntent, in context: Context) async -> Timeline<HavenEntry> { HavenEntry.timeline(pick: configuration.server?.id) }
}
struct HavenWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: WidgetCore.kind, intent: PickServerIntent.self, provider: ConfigProvider()) { HavenEntryView(entry: $0) }
            .configurationDisplayName("Haven unread")
            .description("Unread and mention counts for one server or all of them. Channel names only, never message text.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}
@main
struct HavenWidgets: WidgetBundle {
    var body: some Widget {
        HavenWidget()
        HavenServersWidget()
    }
}
