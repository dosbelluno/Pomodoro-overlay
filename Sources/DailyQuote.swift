import Foundation

struct DailyQuote: Decodable, Equatable {
    let text: String

    static let collection: [DailyQuote] = {
        guard let url = Bundle.main.url(forResource: "DailyQuotes", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let quotes = try? JSONDecoder().decode([DailyQuote].self, from: data),
              quotes.count == 366 else { return [] }
        return quotes
    }()

    static func on(_ date: Date, in calendar: Calendar) -> DailyQuote {
        // Reserve a slot for February 29 so March–December keep their dates every year.
        let monthStarts = [0, 31, 60, 91, 121, 152, 182, 213, 244, 274, 305, 335]
        let index = monthStarts[calendar.component(.month, from: date) - 1] + calendar.component(.day, from: date) - 1
        guard !collection.isEmpty else {
            return DailyQuote(text: "Good things require time.")
        }
        return collection[index]
    }
}
