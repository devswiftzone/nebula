import Nebula

/// One benchmark case: a Nebula page rendered two ways, plus a naive
/// String-interpolation baseline that must produce exactly the same markup.
struct Scenario {
    /// The name shown in the results table.
    let name: String
    /// Renders the page as UTF-8 bytes, appending them to the given buffer.
    let renderBytes: (inout [UInt8]) -> Void
    /// Renders the page with `render()`, through a Swift `String`.
    let renderString: () -> String
    /// Builds the same markup by concatenating interpolated strings.
    let renderNaive: () -> String
}

/// A counter card like the one in the README: a small htmx fragment.
struct CounterCard: HTML {
    var count: Int

    var body: some HTML {
        Div {
            H2("Counter")
            Span("\(count)").class("count")
            Button("+1")
                .class("btn")
                .hxPost("/counter/increment")
                .hxTarget("#counter")
                .hxSwap(.outerHTML)
        }
        .id("counter")
        .class("card")
    }
}

/// One row of the large table page.
struct InventoryRow: Sendable {
    var id: Int
    var name: String
    var quantity: Int
    var price: String
}

/// Escapes text the naive way a String-based template would: character by
/// character, appending to a new `String`.
func naiveEscaped(_ text: String) -> String {
    var escaped = ""
    escaped.reserveCapacity(text.utf8.count)
    for character in text {
        switch character {
        case "&": escaped += "&amp;"
        case "<": escaped += "&lt;"
        case ">": escaped += "&gt;"
        case "\"": escaped += "&quot;"
        case "'": escaped += "&#39;"
        default: escaped.append(character)
        }
    }
    return escaped
}

/// The page shell `Document` writes, built by string interpolation.
func naivePage(title: String, body: String) -> String {
    let head =
        #"<head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>"#
    return "<!DOCTYPE html><html lang=\"en\">\(head)\(naiveEscaped(title))</title></head><body>\(body)</body></html>"
}

/// The three scenarios: a small fragment, a large full page, and an
/// escape-heavy text page.
func makeScenarios() -> [Scenario] {
    [smallFragment(), largePage(), escapeHeavyPage()]
}

private func smallFragment() -> Scenario {
    let card = CounterCard(count: 42)
    return Scenario(
        name: "Small fragment (counter card)",
        renderBytes: { buffer in card.render(into: &buffer) },
        renderString: { card.render() },
        renderNaive: {
            let button =
                ##"<button class="btn" hx-post="/counter/increment" hx-target="#counter" hx-swap="outerHTML">+1</button>"##
            return "<div id=\"counter\" class=\"card\"><h2>Counter</h2><span class=\"count\">\(card.count)</span>"
                + button + "</div>"
        }
    )
}

private func largePage() -> Scenario {
    let rows = (1...1000).map { i in
        InventoryRow(id: i, name: "Component \(i)", quantity: i % 250, price: "$\(i % 97).99")
    }
    let page = Document(title: "Inventory") {
        Main {
            H1("Inventory")
            Table {
                Thead {
                    Tr {
                        Th("ID")
                        Th("Name")
                        Th("Qty")
                        Th("Price")
                    }
                }
                Tbody {
                    ForEach(rows) { row in
                        Tr {
                            Td("\(row.id)")
                            Td(row.name)
                            Td("\(row.quantity)")
                            Td(row.price)
                        }
                    }
                }
            }
            .class("inventory")
        }
    }
    return Scenario(
        name: "Large page (1000-row table)",
        renderBytes: { buffer in page.render(into: &buffer) },
        renderString: { page.render() },
        renderNaive: {
            var body =
                #"<main><h1>Inventory</h1><table class="inventory"><thead><tr><th>ID</th><th>Name</th><th>Qty</th><th>Price</th></tr></thead><tbody>"#
            for row in rows {
                body +=
                    "<tr><td>\(row.id)</td><td>\(naiveEscaped(row.name))</td><td>\(row.quantity)</td><td>\(row.price)</td></tr>"
            }
            body += "</tbody></table></main>"
            return naivePage(title: "Inventory", body: body)
        }
    )
}

private func escapeHeavyPage() -> Scenario {
    let sentence = #"5 < 6 & 7 > 6; Tom & Jerry said "<hi>" and 'bye' — <tags> & "quotes" everywhere. "#
    let paragraphs = (1...120).map { _ in String(repeating: sentence, count: 4) }
    let page = Document(title: "Quotes & Angles") {
        Main {
            ForEach(paragraphs) { paragraph in
                P(paragraph)
            }
        }
    }
    return Scenario(
        name: "Escape-heavy page (120 paragraphs)",
        renderBytes: { buffer in page.render(into: &buffer) },
        renderString: { page.render() },
        renderNaive: {
            var body = "<main>"
            for paragraph in paragraphs {
                body += "<p>\(naiveEscaped(paragraph))</p>"
            }
            body += "</main>"
            return naivePage(title: "Quotes & Angles", body: body)
        }
    )
}
