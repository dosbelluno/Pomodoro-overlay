import SwiftUI

struct HistoryView: View {
    let history: FocusHistory
    let today: Date
    @State private var monthOffset = 0
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    private let dateInk = Color(.sRGB, red: 0x43 / 255.0, green: 0x2A / 255.0, blue: 0x20 / 255.0)
    private let intensityColors = [
        Color(.sRGB, red: 0xE8 / 255.0, green: 0xE6 / 255.0, blue: 0xDF / 255.0),
        Color(.sRGB, red: 0xFF / 255.0, green: 0xE3 / 255.0, blue: 0xCA / 255.0),
        Color(.sRGB, red: 0xFF / 255.0, green: 0xC3 / 255.0, blue: 0x94 / 255.0),
        Color(.sRGB, red: 0xFF / 255.0, green: 0xA5 / 255.0, blue: 0x5F / 255.0),
        Color(.sRGB, red: 0xFF / 255.0, green: 0x79 / 255.0, blue: 0x5E / 255.0)
    ]

    var body: some View {
        let calendar = FocusHistory.localCalendar
        let quote = DailyQuote.on(today, in: calendar)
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

        let content = VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill").foregroundStyle(orange)
                Text("\(streak)-day streak").font(.system(size: 22, weight: .bold, design: .rounded))
            }.padding(.top, 13)
                .accessibilityLabel("Current streak: \(streak) days")
            Text(verbatim: "“\(quote.text)”")
                .font(.system(size: 12, design: .serif)).foregroundStyle(muted)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 3)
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
                        .foregroundStyle(dateInk)
                        .frame(maxWidth: .infinity).frame(height: 23)
                        .background(tile.fill(date > today ? Color.clear : intensityColors[level]))
                        .overlay { if isToday { tile.strokeBorder(dateInk, lineWidth: 1.5).padding(1) } }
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

        ViewThatFits(in: .vertical) {
            content
            ScrollView(.vertical) { content }
        }
    }
}
