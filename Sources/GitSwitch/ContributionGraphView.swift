import SwiftUI
import GitSwitchCore

/// GitHub-style contribution heatmap for the popover: the last ~6 months of
/// the active account's calendar, with a hover tooltip showing per-day counts.
struct ContributionGraphView: View {
    let calendar: ContributionCalendar

    @Environment(\.colorScheme) private var colorScheme
    @State private var hovered: HoveredCell?

    private struct HoveredCell: Equatable {
        let column: Int
        let row: Int
        let day: ContributionDay
    }

    private let cellSize: CGFloat = 9
    private let cellGap: CGFloat = 2
    private let weeksShown = 26

    private var weeks: [[ContributionDay]] { Array(calendar.weeks.suffix(weeksShown)) }
    private var gridWidth: CGFloat { CGFloat(weeks.count) * (cellSize + cellGap) - cellGap }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(calendar.total) contributions in the last year")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)

            HStack(alignment: .top, spacing: cellGap) {
                ForEach(weeks.indices, id: \.self) { column in
                    VStack(spacing: cellGap) {
                        ForEach(0..<7, id: \.self) { row in
                            cell(column: column, row: row)
                        }
                    }
                }
            }
            .overlay(alignment: .topLeading) {
                if let hovered { tooltip(for: hovered) }
            }
        }
    }

    @ViewBuilder
    private func cell(column: Int, row: Int) -> some View {
        let day: ContributionDay? = row < weeks[column].count ? weeks[column][row] : nil
        RoundedRectangle(cornerRadius: 2, style: .continuous)
            .fill(color(for: day))
            .frame(width: cellSize, height: cellSize)
            .onHover { inside in
                if inside, let day {
                    hovered = HoveredCell(column: column, row: row, day: day)
                } else if hovered?.column == column, hovered?.row == row {
                    hovered = nil
                }
            }
    }

    private func tooltip(for cell: HoveredCell) -> some View {
        let estimatedWidth: CGFloat = 150
        let cellCenterX = CGFloat(cell.column) * (cellSize + cellGap) + cellSize / 2
        let x = min(max(cellCenterX - estimatedWidth / 2, 0), max(gridWidth - estimatedWidth, 0))
        let y = CGFloat(cell.row) * (cellSize + cellGap) - 28

        return Text(label(for: cell.day))
            .font(.system(size: 10.5, weight: .medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
            )
            .frame(width: estimatedWidth)
            .offset(x: x, y: y)
            .allowsHitTesting(false)
    }

    private func label(for day: ContributionDay) -> String {
        let count = day.count == 0 ? "No" : "\(day.count)"
        let noun = day.count == 1 ? "contribution" : "contributions"
        return "\(count) \(noun) on \(formattedDate(day.date))"
    }

    private func formattedDate(_ isoDate: String) -> String {
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: isoDate) else { return isoDate }
        let output = DateFormatter()
        output.dateFormat = "MMM d"
        return output.string(from: date)
    }

    /// GitHub's own light/dark green ramps, keyed by the API's quartile level.
    private func color(for day: ContributionDay?) -> Color {
        guard let day else { return .clear }
        if day.level <= 0 {
            return Color.primary.opacity(colorScheme == .dark ? 0.09 : 0.07)
        }
        let palette: [Color] = colorScheme == .dark
            ? [Color(red: 0.055, green: 0.267, blue: 0.161),  // #0e4429
               Color(red: 0.000, green: 0.427, blue: 0.196),  // #006d32
               Color(red: 0.149, green: 0.651, blue: 0.255),  // #26a641
               Color(red: 0.224, green: 0.827, blue: 0.325)]  // #39d353
            : [Color(red: 0.608, green: 0.914, blue: 0.659),  // #9be9a8
               Color(red: 0.251, green: 0.769, blue: 0.388),  // #40c463
               Color(red: 0.188, green: 0.631, blue: 0.306),  // #30a14e
               Color(red: 0.129, green: 0.431, blue: 0.224)]  // #216e39
        return palette[min(day.level, 4) - 1]
    }
}
