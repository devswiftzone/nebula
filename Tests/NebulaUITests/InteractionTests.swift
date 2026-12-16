import NebulaUI
import Testing

private let increment = Action("counter.increment") { _ in }
private let toggle = Action("todo.toggle", input: Int.self) { _, _ in }
private let save = Action("note.save") { _ in }

@Suite struct InteractionTests {
    @Test func clicksRunActions() {
        #expect(
            Button("+1").onClick(increment).render()
                == #"<button hx-post="/_nebula/actions/counter.increment" hx-trigger="click" hx-swap="none">+1</button>"#
        )
    }

    @Test func actionsReceiveTheirInput() {
        let html = Input().type("checkbox").onChange(toggle, 7).render()
        #expect(html.contains(#"hx-post="/_nebula/actions/todo.toggle" hx-trigger="change" hx-swap="none""#))
        #expect(html.contains(#"hx-vals="{&quot;value&quot;:&quot;7&quot;}""#))
    }

    @Test func otherEvents() {
        #expect(Div {}.onHover(increment).render().contains(#"hx-trigger="mouseenter""#))
        #expect(Div {}.onMouseLeave(increment).render().contains(#"hx-trigger="mouseleave""#))
        #expect(Div {}.onDoubleClick(toggle, 1).render().contains(#"hx-trigger="dblclick""#))
        #expect(Input().on(.input(delay: .milliseconds(250)), save).render().contains("input changed delay:250ms"))
        #expect(
            Div {}.on("keyup[key=='Enter']", save, basePath: "/actions/").render().contains(
                #"hx-post="/actions/note.save""#))
    }

    @Test func formsCanShowWhatTheActionReturns() {
        let html = Form {}.onSubmit(save, target: "#note", swap: .innerHTML).render()
        #expect(html.contains(##"hx-trigger="submit" hx-target="#note" hx-swap="innerHTML""##))
    }

    @Test func hoverStylesUseAlpine() {
        let html = Button("Go").hoverStyle { $0.background(.blue).scaleEffect(1.05) }.render()
        #expect(html.contains(#"x-data="{ nebulaHover: false }""#))
        #expect(html.contains(#"x-on:mouseenter="nebulaHover = true" x-on:mouseleave="nebulaHover = false""#))
        #expect(
            html.contains(
                #"x-bind:style="nebulaHover ? { &#39;background-color&#39;: &#39;#007aff&#39;, &#39;scale&#39;: &#39;1.05&#39; } : {}""#
            )
        )
        #expect(html.contains(#"style="transition: all 0.15s ease""#))
    }

    @Test func hoverStylesKeepAnAlpineScope() {
        let html = Div {}.xData("{ open: false }").hoverStyle(animated: false) { $0.opacity(0.5) }.render()
        #expect(html.contains(#"x-data="{ ...({ open: false }), nebulaHover: false }""#))
        #expect(!html.contains("transition"))
    }
}
