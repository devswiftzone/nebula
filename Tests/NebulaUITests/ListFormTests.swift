import Testing

@testable import NebulaUI

@Suite struct ListTests {
    @Test func staticRows() {
        let html = List {
            Text("A")
            "B"
        }
        .listStyle(.plain)
        .render()
        #expect(html.contains(#"<ul role="list" class="nebula-list n-"#))
        #expect(html.hasSuffix(#"<li class="nebula-row">A</li><li class="nebula-row">B</li></ul>"#))
        #expect(html.hasPrefix("<style data-nebula-styles>"))
        #expect(html.contains(".nebula-row+.nebula-row::before{content:\"\";position:absolute"))
    }

    @Test func rowsFromData() {
        let rows = #"<li class="nebula-row">1</li><li class="nebula-row">2</li></ul>"#
        #expect(List([1, 2]) { Text("\($0)") }.listStyle(.plain).render().hasSuffix(rows))
        #expect(List { ForEach([1, 2]) { Text("\($0)") } }.listStyle(.plain).render().hasSuffix(rows))
        let numbers = [1, 2]
        #expect(
            List {
                for number in numbers {
                    Text("\(number)")
                }
            }
            .listStyle(.plain).render().hasSuffix(rows))
        #expect(List([Int]()) { Text("\($0)") }.listStyle(.plain).render().hasSuffix(#""></ul>"#))
    }

    @Test func sections() {
        let html = List {
            Section("Account", footer: "Your details.") { Text("Name") }
        }
        .listStyle(.plain)
        .render()
        #expect(
            html.contains(
                #"<li class="nebula-list-section"><section class="nebula-section"><h3 class="nebula-section-header">Account</h3>"#
                    + #"<ul role="list" class="nebula-section-rows"><li class="nebula-row">Name</li></ul>"#
                    + #"<footer class="nebula-section-footer">Your details.</footer></section></li>"#
            ))

        let custom = Section {
            Text("Row")
        } header: {
            Strong("Head")
        } footer: {
            Em("Foot")
        }.render()
        #expect(
            custom
                == #"<section class="nebula-section"><header class="nebula-section-header"><strong>Head</strong></header>"#
                + #"<ul role="list" class="nebula-section-rows"><li class="nebula-row">Row</li></ul>"#
                + #"<footer class="nebula-section-footer"><em>Foot</em></footer></section>"#
        )
        #expect(
            Section {
                Text("Row")
            } header: {
                Text("H")
            }.render().contains("<header"))
        #expect(!Section(footer: "Only") { Text("Row") }.render().contains("<h3"))
        #expect(!Section("") { Text("Row") }.render().contains("<h3"))
        #expect(Section("<b>") { Text("1 < 2") }.render().contains("&lt;b&gt;</h3>"))
        #expect(Section("<b>") { Text("1 < 2") }.render().contains("1 &lt; 2</li>"))
    }

    @Test func insetGroupedPutsLooseRowsInSections() {
        let html = List {
            Text("A")
            Section("S") { Text("B") }
            Text("C")
            Text("D")
        }
        .render()
        let loose = { (rows: String) in
            #"<li class="nebula-list-section"><section class="nebula-section"><ul role="list" class="nebula-section-rows">"#
                + rows + "</ul></section></li>"
        }
        #expect(html.contains(loose(#"<li class="nebula-row">A</li>"#)))
        #expect(html.contains(loose(#"<li class="nebula-row">C</li><li class="nebula-row">D</li>"#)))
        #expect(html.contains(#"<h3 class="nebula-section-header">S</h3>"#))
        #expect(html.contains(".nebula-section-rows{background-color:light-dark("))
        #expect(ListStyle.automatic == .insetGrouped)
    }

    @Test func stylesHaveTheirOwnRules() {
        let styles: [ListStyle] = [.plain, .inset, .insetGrouped, .sidebar]
        #expect(Set(styles.map(\.className)).count == 4)
        #expect(ListStyle.sidebar.rule(for: "x").contains(".x .nebula-row:has([aria-current=page])"))
        #expect(!ListStyle.sidebar.rule(for: "x").contains("::before"))
        #expect(ListStyle.inset.rule(for: "x").contains(".x{background-color:"))

        // Two lists of the same style share one rule.
        let page = Div {
            List { Text("A") }
            List { Text("B") }
        }
        .render()
        #expect(page.ranges(of: "{list-style:none").count == 1)
    }

    @Test func listsTakeModifiers() {
        let html = List { Text("A") }.id("inbox").padding(8).render()
        #expect(html.contains(#"<ul role="list" class="nebula-list n-"#))
        #expect(html.contains(#" id="inbox" style="padding: 8px">"#))
    }

    @Test func rowSettings() {
        let html = List {
            Text("A").listRowSeparator(.hidden)
            Text("B").listRowBackground(.red).listRowInsets(EdgeInsets(top: 4, leading: 20))
            Text("C").listRowSeparator(.visible)
        }
        .listStyle(.plain)
        .render()
        #expect(html.contains(#"<li class="nebula-row" data-separator="hidden">A</li>"#))
        #expect(
            html.contains(
                #"<li class="nebula-row" style="background-color: #ff3b30; padding-top: 4px; padding-inline-start: 20px; "#
                    + #"padding-bottom: 0px; padding-inline-end: 0px">B</li>"#))
        #expect(html.contains(#"<li class="nebula-row">C</li>"#))
        #expect(html.contains("[data-separator=hidden]+.nebula-row::before{display:none}"))

        let chained: ListRow<Text> = Text("A").listRowSeparator(.hidden).listRowBackground(.red)
        #expect(chained.render() == "A")
        #expect(List([1]) { _ in chained }.render().contains(#"data-separator="hidden" style="#))
    }

    @Test func badges() {
        let html = Text("Inbox").badge(3).render()
        #expect(html.contains("<div style=\"flex: 1 1 auto; min-width: 0\">Inbox</div><span style="))
        #expect(html.contains("font-variant-numeric: tabular-nums\">3</span>"))
        #expect(!Text("Inbox").badge(0).render().contains("<span"))
        #expect(!Text("Inbox").badge(nil).render().contains("<span"))
        #expect(Text("Inbox").badge("New").render().contains(">New</span>"))

        let row = List { Text("Inbox").listRowSeparator(.hidden).badge(2) }.render()
        #expect(row.contains(#"<li class="nebula-row" data-separator="hidden"><div"#))
        #expect(row.contains(">2</span>"))
    }

    @Test func labeledContent() {
        #expect(
            LabeledContent("Version", value: "1.2").render()
                == #"<div style="display: flex; flex-direction: row; align-items: center; gap: 16px"><span>Version</span>"#
                + #"<span style="color: light-dark(rgb(60 60 67 / 0.6), rgb(235 235 245 / 0.6)); text-align: end; "#
                + #"margin-inline-start: auto">1.2</span></div>"#
        )
        #expect(LabeledContent("Plan") { Strong("Pro") }.render().contains("<strong>Pro</strong></span>"))
    }

    @Test func contentUnavailable() {
        let plain = ContentUnavailableView("No to-dos", description: "Add one above.").render()
        #expect(plain.contains(">No to-dos</p>"))
        #expect(plain.contains(">Add one above.</p>"))
        #expect(!plain.contains("aria-hidden"))
        #expect(plain.contains("text-align: center"))

        let withIcon = ContentUnavailableView("Empty") {
            Span("★")
        } actions: {
            Button("Add")
        }.render()
        #expect(withIcon.contains(#"<div aria-hidden="true" style="#))
        #expect(withIcon.contains("<span>★</span></div>"))
        #expect(withIcon.contains("<button>Add</button>"))
        #expect(!withIcon.contains("</p><p"))
    }
}

private struct Item: Identifiable {
    let id: Int
    let name: String
}

private let items = [Item(id: 1, name: "One"), Item(id: 2, name: "Two")]
private let deleteItem = Action("items.delete", input: Int.self) { _, _ in }
private let selectItem = Action("items.select", input: Int.self) { _, _ in }
private let search = Action(responding: "items.search", input: String.self) { _, _ in .none }

@Suite struct InteractiveListTests {
    @Test func deleteButtons() {
        let html = List(items) { Text($0.name) }.onDelete(deleteItem).listStyle(.plain).render()
        #expect(
            html.contains(
                #"<li class="nebula-row nebula-swipe"><div class="nebula-swipe-track"><div class="nebula-row-content">One</div>"#
                    + #"<div class="nebula-swipe-actions"><button type="button" class="nebula-delete" "#
                    + #"style="--nebula-tint: #ff3b30" hx-post="/_nebula/actions/items.delete" hx-trigger="click" "#
                    + #"hx-swap="none" hx-vals="{&quot;value&quot;:&quot;1&quot;}">Delete</button></div></div></li>"#
            ))
        #expect(html.contains("&quot;value&quot;:&quot;2&quot;"))
        #expect(html.contains(".nebula-swipe:is(:hover,:focus-within) .nebula-swipe-actions{opacity:1}"))
        #expect(html.contains("scroll-snap-type:x mandatory"))

        // Rows without an id, and ids the action cannot take, get no button.
        #expect(!List { Text("A") }.onDelete(deleteItem).render().contains("nebula-delete"))
        let named = List(["a", "b"], id: \.self) { Text($0) }
        #expect(!named.onDelete(deleteItem).render().contains("nebula-delete"))
        #expect(
            named.onDelete(Action("names.delete", input: String.self) { _, _ in }).render().contains("nebula-delete"))
    }

    @Test func deleteAsksFirst() {
        let html = List(items) { Text($0.name) }.onDelete(deleteItem, label: "Remove", confirm: "Remove it?").render()
        #expect(html.contains(#"x-data="{ nebulaConfirmDelete: false }" style="display: contents""#))
        #expect(html.contains(#"x-on:click="nebulaConfirmDelete = true">Remove</button><dialog "#))
        #expect(html.contains("Remove it?</h2>"))
        #expect(html.contains(#"hx-post="/_nebula/actions/items.delete""#))
        #expect(html.ranges(of: "<dialog").count == 2)
    }

    @Test func swipeActions() {
        let html = List {
            Text("Mail").swipeActions {
                Button("Archive")
                Button("Delete").tint(.red)
            }
            .listRowSeparator(.hidden)
        }
        .render()
        #expect(
            html.contains(
                #"<li class="nebula-row nebula-swipe" data-separator="hidden"><div class="nebula-swipe-track">"#
                    + #"<div class="nebula-row-content">Mail</div><div class="nebula-swipe-actions"><button>Archive</button>"#
                    + #"<button style="--nebula-tint: #ff3b30">Delete</button></div></div></li>"#
            ))
        #expect(Text("Mail").swipeActions { Button("X") }.render() == "Mail")

        // Swipe actions and a delete button share the row's trailing edge.
        let both = List(items) { item in Text(item.name).swipeActions { Button("Pin") } }.onDelete(deleteItem).render()
        #expect(both.contains(#"<button>Pin</button><button type="button" class="nebula-delete""#))
    }

    @Test func selection() {
        let html = List(items, selection: 2, action: selectItem) { Text($0.name) }.listStyle(.plain).render()
        #expect(
            html.contains(
                #"<li class="nebula-row nebula-selectable"><button type="button" class="nebula-row-button" aria-pressed="false" "#
                    + #"hx-post="/_nebula/actions/items.select" hx-trigger="click" hx-swap="none" "#
                    + #"hx-vals="{&quot;value&quot;:&quot;1&quot;}">One</button></li>"#
            ))
        #expect(html.contains(#"aria-pressed="true" hx-post="/_nebula/actions/items.select""#))
        #expect(html.contains(".nebula-selectable:has(.nebula-row-button[aria-pressed=true])"))
        #expect(
            !List(items, selection: nil, action: selectItem) { Text($0.name) }.render().contains(
                #"aria-pressed="true""#))
    }

    @Test func searchFields() {
        let html = SearchField(text: "mi\"lk", prompt: "Search to-dos", action: search, target: "#todos").render()
        #expect(html.contains(#"<input type="search" name="value" value="mi&quot;lk" placeholder="Search to-dos" "#))
        #expect(
            html.contains(#"aria-label="Search to-dos" autocomplete="off" hx-post="/_nebula/actions/items.search""#))
        #expect(
            html.contains(##"hx-trigger="input changed delay:300ms, search" hx-target="#todos" hx-swap="outerHTML""##))
        #expect(html.contains(#"hx-sync="this:replace""#))
        #expect(!html.contains("hx-vals"))

        let live = SearchField(action: search, delay: .milliseconds(500)).render()
        #expect(live.contains(#"delay:500ms, search" hx-swap="none""#))

        let wrapped = Div {}.id("results").searchable(action: search, target: "#results").render()
        #expect(wrapped.contains(#"<input type="search""#))
        #expect(wrapped.contains(#"<div id="results"></div></div>"#))
        #expect(wrapped.contains("align-items: stretch"))
    }

    @Test func formStyles() {
        let html = Form {
            Section("Profile") { Text("Name") }
        }
        .formStyle(.grouped)
        .render()
        let className = FormStyle.grouped.className
        #expect(html.contains(#"<form class="\#(className)"><section class="nebula-section">"#))
        #expect(html.contains(".\(className) .nebula-section-rows{background-color:light-dark("))
        #expect(html.contains(".\(className) .nebula-row>label{display:flex !important"))
        #expect(
            html.contains("@media (max-width:639px){.\(className) .nebula-field{grid-template-columns:minmax(0,1fr)}}"))
        #expect(FormStyle.columns.className != className)
        #expect(FormStyle.columns.rule(for: "f").contains(".f .nebula-field>label{text-align:end}"))
        #expect(
            Div {}.formStyle(.columns).formStyle(.columns).render().ranges(
                of: "{display:flex;flex-direction:column;gap:24px}"
            )
            .count == 1)
    }
}
