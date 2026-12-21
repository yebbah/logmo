import SwiftUI

/// The text that will be shared, laid out to read: sections, lists and tables you can scroll sideways, with Copy and Share on top.
struct WeekExportPreviewSheet: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    let text: String
    @State private var copied = false

    private var shownBlocks: [PreviewBlock] {
        let all = WeekExportPreview.blocks(text)
        #if DEBUG
        return Array(all.dropFirst(UserDefaults.standard.integer(forKey: "previewSkip")))      // -previewSkip N: screenshots of later blocks
        #else
        return all
        #endif
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("This is exactly what you will paste. Tables scroll sideways.").font(.footnote).foregroundStyle(theme.muted)
                    ForEach(Array(shownBlocks.enumerated()), id: \.offset) { _, b in block(b) }
                }
                .padding()
            }
            .background(theme.bg)
            .navigationTitle("Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        UIPasteboard.general.string = text
                        copied = true
                        Task { try? await Task.sleep(for: .seconds(2)); copied = false }
                    } label: { Image(systemName: copied ? "checkmark" : "doc.on.doc") }
                    ShareLink(item: text) { Image(systemName: "square.and.arrow.up") }
                }
            }
        }
        .presentationDetents([.large])
    }

    @ViewBuilder private func block(_ b: PreviewBlock) -> some View {
        switch b {
        case .heading(let h):
            Text(h).font(.headline).padding(.top, 6)
        case .paragraph(let p):
            Text(p).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(theme.card, in: RoundedRectangle(cornerRadius: 12))
        case .bullets(let items):
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, i in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Circle().fill(theme.accent).frame(width: 5, height: 5).offset(y: -2)
                        Text(i).font(.footnote).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(theme.card, in: RoundedRectangle(cornerRadius: 12))
        case .table(let header, let rows):
            ScrollView(.horizontal, showsIndicators: true) {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 0) {
                    GridRow { ForEach(Array(header.enumerated()), id: \.offset) { _, h in cell(h).font(.caption2.weight(.semibold)).foregroundStyle(theme.muted) } }
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                        Divider().gridCellUnsizedAxes(.horizontal).gridCellColumns(max(1, header.count))
                        GridRow {
                            ForEach(Array(r.enumerated()), id: \.offset) { c, v in
                                cell(v).font(.caption).monospacedDigit().fontWeight(c == 0 ? .semibold : .regular)
                            }
                        }
                    }
                }
                .padding(.horizontal, 12).padding(.vertical, 4)
            }
            .background(theme.card, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private func cell(_ s: String) -> some View {
        Text(s.isEmpty ? " " : s).lineLimit(3).frame(maxWidth: 230, alignment: .leading).fixedSize(horizontal: true, vertical: false).padding(.vertical, 7)
    }
}
