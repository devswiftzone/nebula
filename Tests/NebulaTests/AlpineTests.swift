import Nebula
import Testing

@Suite struct AlpineTests {
    @Test func dropdown() {
        let html = Div {
            Button("Menu").xOn("click", "open = !open")
            Ul {
                Li("Profile")
            }
            .xShow("open")
            .xTransition()
            .xOn("click", "open = false", modifiers: .outside)
            .xCloak()
        }
        .xData("{ open: false }")
        #expect(
            html.render()
                == #"<div x-data="{ open: false }"><button x-on:click="open = !open">Menu</button><ul x-show="open" x-transition x-on:click.outside="open = false" x-cloak><li>Profile</li></ul></div>"#
        )
    }

    @Test func modelAndBindings() {
        let html = Input()
            .xModel("query", modifiers: .lazy, .trim)
            .xBind("class", "{ 'error': !valid }")
            .xOn("keydown", "search()", modifiers: .enter, .prevent, .debounce(.milliseconds(500)))
        #expect(
            html.render()
                == #"<input x-model.lazy.trim="query" x-bind:class="{ &#39;error&#39;: !valid }" x-on:keydown.enter.prevent.debounce.500ms="search()">"#
        )
    }

    @Test func templates() {
        let html = Template { Li { Span().xText("todo.title") } }
            .xFor("todo in todos")
            .xKey("todo.id")
        #expect(
            html.render()
                == #"<template x-for="todo in todos" :key="todo.id"><li><span x-text="todo.title"></span></li></template>"#
        )
    }

    @Test func transitionPhases() {
        let html = Div()
            .xShow("open")
            .xTransition(.enter, "transition ease-out duration-200")
            .xTransition(.enterStart, "opacity-0")
        #expect(
            html.render()
                == #"<div x-show="open" x-transition:enter="transition ease-out duration-200" x-transition:enter-start="opacity-0"></div>"#
        )
    }
}
