import SwiftUI
import UIKit
import WidgetKit
extension Color { init(widget rgb: UInt32) { self.init(.sRGB, red: Double((rgb >> 16) & 0xFF) / 255, green: Double((rgb >> 8) & 0xFF) / 255, blue: Double(rgb & 0xFF) / 255, opacity: 1) } }
struct HavenWidgetCard: View {
    let summary: WidgetCore.Summary
    let look: WidgetCore.Look
    let servers: [WidgetCore.Server]
    let medium: Bool
    private var one: Bool { !summary.server.isEmpty }
    private var entry: WidgetCore.Server? { servers.first { WidgetCore.same($0.url, summary.server) } }
    private var title: String { one ? (entry?.name.isEmpty == false ? entry?.name : nil) ?? (summary.name.isEmpty ? WidgetCore.host(summary.server) : summary.name) : "All servers" }
    private func count(_ n: Int) -> String { n > 99 ? "99+" : String(n) }
    private func label(_ l: WidgetCore.Line) -> String { (l.row.dm ? "Direct message" : l.row.name.isEmpty ? l.row.code : l.row.name) + (one ? "" : "  ·  " + (l.serverName.isEmpty ? WidgetCore.host(l.server) : l.serverName)) }
    private var icon: some View {
        Group {
            if let ui = entry.flatMap({ $0.icon.isEmpty ? nil : $0.icon }).flatMap({ $0.split(separator: ",", maxSplits: 1).last }).flatMap({ Data(base64Encoded: String($0)) }).flatMap(UIImage.init(data:)) { Image(uiImage: ui).resizable().scaledToFill().clipShape(Circle()) }
            else { Image(systemName: one ? "number.circle.fill" : "bubble.left.and.bubble.right.fill").resizable().scaledToFit().foregroundColor(Color(widget: look.accent)) }
        }.frame(width: medium ? 24 : 20, height: medium ? 24 : 20)
    }
    private func pill(_ text: String, _ size: CGFloat) -> some View { Text(text).font(.system(size: size, weight: .bold)).foregroundColor(Color(widget: look.on)).padding(.horizontal, 7).padding(.vertical, 1).background(Capsule().fill(Color(widget: look.accent))) }
    private var mention: some View { Group { if summary.mentions > 0 { pill("@" + count(summary.mentions), 11) } } }
    private func row(_ l: WidgetCore.Line) -> some View {
        let hot = l.row.mentions > 0
        return HStack(spacing: 7) {
            Text(label(l)).font(.system(size: medium ? 13 : 12)).foregroundColor(Color(widget: hot ? look.text : look.muted)).lineLimit(1)
            Spacer(minLength: 4)
            if hot { pill(count(l.row.unread), 11) } else { Text(count(l.row.unread)).font(.system(size: 11, weight: .bold)).foregroundColor(Color(widget: look.muted)) }
        }
    }
    @ViewBuilder private func linked(_ l: WidgetCore.Line) -> some View {
        if let url = WidgetCore.link(server: l.server, channel: l.row.code) { Link(destination: url) { row(l) } } else { row(l) }
    }
    private var rows: some View {
        let shown = Array(summary.lines.prefix(medium ? WidgetCore.shown : 1))
        return VStack(alignment: .leading, spacing: medium ? 5 : 3) {
            ForEach(Array(shown.enumerated()), id: \.offset) { _, l in if medium { linked(l) } else { row(l) } }
            if shown.isEmpty { Text(summary.known || !one ? "All caught up" : "Open Haven to sync").font(.system(size: medium ? 13 : 12)).foregroundColor(Color(widget: look.muted)).lineLimit(2) }
        }
    }
    private var counts: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(count(summary.unread)).font(.system(size: medium ? 19 : 30, weight: .bold)).foregroundColor(Color(widget: summary.unread > 0 ? look.text : look.muted)).lineLimit(1).minimumScaleFactor(0.7)
            Text("unread").font(.system(size: 11)).foregroundColor(Color(widget: look.muted))
            if !medium { Spacer(minLength: 2) }
            mention
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: medium ? 7 : 4) {
            HStack(spacing: 8) {
                icon
                Text(title).font(.system(size: medium ? 14 : 13, weight: .bold)).foregroundColor(Color(widget: look.text)).lineLimit(1)
                if medium { Spacer(minLength: 4); counts }
            }
            if !medium { counts }
            rows
            Spacer(minLength: 0)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
