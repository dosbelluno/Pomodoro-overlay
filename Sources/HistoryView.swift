import SwiftUI

struct HistoryView: View {
    let history: FocusHistory
    let today: Date
    @State private var monthOffset = 0
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    private let intensityColors = [
        Color(red: 0.91, green: 0.90, blue: 0.86),
        Color(red: 0.98, green: 0.83, blue: 0.70),
        Color(red: 0.94, green: 0.62, blue: 0.40),
        Color(red: 0.74, green: 0.32, blue: 0.15),
        Color(red: 0.49, green: 0.18, blue: 0.08)
    ]

    var body: some View {
        let calendar = FocusHistory.localCalendar
        let thisMonth = calendar.dateInterval(of: .month, for: today)!.start
        let month = calendar.date(byAdding: .month, value: monthOffset, to: thisMonth)!
        let firstColumn = calendar.component(.weekday, from: month) - 1
        let dates = calendar.range(of: .day, in: .month, for: month)!.map {
            calendar.date(byAdding: .day, value: $0 - 1, to: month)!
        }
        let activeDays = dates.filter { history.contains($0, in: calendar) }.count
        let streak = history.streak(on: today, in: calendar)
        let monthName = calendar.monthSymbols[calendar.component(.month, from: month) - 1]
        let year = calendar.component(.year, from: month)

        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill").foregroundStyle(orange)
                Text("\(streak)-day streak").font(.system(size: 22, weight: .bold, design: .rounded))
            }.padding(.top, 13)
                .accessibilityLabel("Current streak: \(streak) days")
            Text("Darker days mean more completed focus periods.")
                .font(.system(size: 11)).foregroundStyle(muted).padding(.top, 2)
            HStack(spacing: 3) {
                Text(verbatim: "\(monthName) \(year)")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                IconButton(icon: "chevron.left", label: "Previous month") { monthOffset -= 1 }
                IconButton(icon: "chevron.right", label: "Next month") { monthOffset += 1 }
                    .disabled(monthOffset == 0)
            }.padding(.top, 7)
            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(calendar.veryShortStandaloneWeekdaySymbols.indices, id: \.self) { index in
                    Text(verbatim: calendar.veryShortStandaloneWeekdaySymbols[index])
                        .font(.system(size: 10, weight: .semibold)).foregroundStyle(muted)
                        .frame(height: 19).accessibilityHidden(true)
                }
                ForEach(0..<firstColumn, id: \.self) { _ in Color.clear.frame(height: 23) }
                ForEach(dates, id: \.self) { date in
                    let count = history.count(on: date, in: calendar)
                    let level = min(count, intensityColors.count - 1)
                    let prefix = history.isLowerBound(on: date, in: calendar) ? "At least " : ""
                    let detail = "\(prefix)\(count) focus \(count == 1 ? "period" : "periods") completed"
                    let tile = RoundedRectangle(cornerRadius: 5, style: .continuous)
                    let isToday = calendar.isDate(date, inSameDayAs: today)
                    let day = calendar.component(.day, from: date)
                    Text(verbatim: String(day))
                        .font(.system(size: 12, weight: isToday || count > 0 ? .bold : .regular))
                        .foregroundStyle(level >= 3 ? Color.white : .primary)
                        .frame(maxWidth: .infinity).frame(height: 23)
                        .background(tile.fill(date > today ? Color.clear : intensityColors[level]))
                        .overlay { if isToday { tile.strokeBorder(level >= 3 ? paper : orange, lineWidth: 1.5).padding(1) } }
                        .padding(.horizontal, 2)
                        .help(detail)
                        .accessibilityLabel("\(monthName) \(day), \(year)\(isToday ? ", today" : ""), \(detail)")
                }
            }
            Spacer(minLength: 2)
            Divider()
            HStack(spacing: 4) {
                Text("\(activeDays) active \(activeDays == 1 ? "day" : "days")")
                    .font(.system(size: 11, weight: .medium)).foregroundStyle(muted)
                Spacer()
                Text("Less")
                ForEach(intensityColors.indices, id: \.self) { level in
                    RoundedRectangle(cornerRadius: 2).fill(intensityColors[level])
                        .frame(width: 10, height: 10)
                        .help(level == 4 ? "4 or more focus periods" : "\(level) focus \(level == 1 ? "period" : "periods")")
                }
                Text("More")
            }.font(.system(size: 10)).foregroundStyle(muted).padding(.vertical, 10)
        }.padding(.horizontal, 18)
    }
}
