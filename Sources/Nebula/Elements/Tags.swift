// Every HTML element Nebula knows, with the traits that decide which
// element-specific modifiers it gets. To use an element Nebula does not list,
// declare your own `HTMLTagDefinition`.

/// The kinds of HTML element. You use them through aliases such as ``Div``.
public enum Tags {
    public enum html: HTMLTagDefinition { public static var name: String { "html" } }
    public enum head: HTMLTagDefinition { public static var name: String { "head" } }
    public enum body: HTMLTagDefinition, HTMLTextTag { public static var name: String { "body" } }
    public enum title: HTMLTagDefinition, HTMLTextTag { public static var name: String { "title" } }
    public enum meta: HTMLVoidTag, HTMLTrait.Name, HTMLTrait.MetaContent { public static var name: String { "meta" } }
    public enum link: HTMLVoidTag, HTMLTrait.Href, HTMLTrait.Rel, HTMLTrait.TypeAttribute {
        public static var name: String { "link" }
    }
    public enum base: HTMLVoidTag, HTMLTrait.Href, HTMLTrait.Target { public static var name: String { "base" } }
    public enum style: HTMLTagDefinition { public static var name: String { "style" } }
    public enum script: HTMLTagDefinition, HTMLTrait.Src, HTMLTrait.TypeAttribute, HTMLTrait.ScriptLoading {
        public static var name: String { "script" }
    }
    public enum noscript: HTMLTagDefinition, HTMLTextTag { public static var name: String { "noscript" } }
    public enum header: HTMLTagDefinition, HTMLTextTag { public static var name: String { "header" } }
    public enum footer: HTMLTagDefinition, HTMLTextTag { public static var name: String { "footer" } }
    public enum main: HTMLTagDefinition, HTMLTextTag { public static var name: String { "main" } }
    public enum nav: HTMLTagDefinition, HTMLTextTag { public static var name: String { "nav" } }
    public enum section: HTMLTagDefinition, HTMLTextTag { public static var name: String { "section" } }
    public enum article: HTMLTagDefinition, HTMLTextTag { public static var name: String { "article" } }
    public enum aside: HTMLTagDefinition, HTMLTextTag { public static var name: String { "aside" } }
    public enum address: HTMLTagDefinition, HTMLTextTag { public static var name: String { "address" } }
    public enum div: HTMLTagDefinition, HTMLTextTag { public static var name: String { "div" } }
    public enum span: HTMLTagDefinition, HTMLTextTag { public static var name: String { "span" } }
    public enum p: HTMLTagDefinition, HTMLTextTag { public static var name: String { "p" } }
    public enum h1: HTMLTagDefinition, HTMLTextTag { public static var name: String { "h1" } }
    public enum h2: HTMLTagDefinition, HTMLTextTag { public static var name: String { "h2" } }
    public enum h3: HTMLTagDefinition, HTMLTextTag { public static var name: String { "h3" } }
    public enum h4: HTMLTagDefinition, HTMLTextTag { public static var name: String { "h4" } }
    public enum h5: HTMLTagDefinition, HTMLTextTag { public static var name: String { "h5" } }
    public enum h6: HTMLTagDefinition, HTMLTextTag { public static var name: String { "h6" } }
    public enum a: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Href, HTMLTrait.Rel, HTMLTrait.Target {
        public static var name: String { "a" }
    }
    public enum strong: HTMLTagDefinition, HTMLTextTag { public static var name: String { "strong" } }
    public enum em: HTMLTagDefinition, HTMLTextTag { public static var name: String { "em" } }
    public enum b: HTMLTagDefinition, HTMLTextTag { public static var name: String { "b" } }
    public enum i: HTMLTagDefinition, HTMLTextTag { public static var name: String { "i" } }
    public enum small: HTMLTagDefinition, HTMLTextTag { public static var name: String { "small" } }
    public enum mark: HTMLTagDefinition, HTMLTextTag { public static var name: String { "mark" } }
    public enum abbr: HTMLTagDefinition, HTMLTextTag { public static var name: String { "abbr" } }
    public enum sub: HTMLTagDefinition, HTMLTextTag { public static var name: String { "sub" } }
    public enum sup: HTMLTagDefinition, HTMLTextTag { public static var name: String { "sup" } }
    public enum kbd: HTMLTagDefinition, HTMLTextTag { public static var name: String { "kbd" } }
    public enum code: HTMLTagDefinition, HTMLTextTag { public static var name: String { "code" } }
    public enum pre: HTMLTagDefinition, HTMLTextTag { public static var name: String { "pre" } }
    public enum blockquote: HTMLTagDefinition, HTMLTextTag { public static var name: String { "blockquote" } }
    public enum time: HTMLTagDefinition, HTMLTextTag, HTMLTrait.DateTime { public static var name: String { "time" } }
    public enum br: HTMLVoidTag { public static var name: String { "br" } }
    public enum hr: HTMLVoidTag { public static var name: String { "hr" } }
    public enum wbr: HTMLVoidTag { public static var name: String { "wbr" } }
    public enum ul: HTMLTagDefinition, HTMLTextTag { public static var name: String { "ul" } }
    public enum ol: HTMLTagDefinition, HTMLTextTag, HTMLTrait.TypeAttribute { public static var name: String { "ol" } }
    public enum li: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Value { public static var name: String { "li" } }
    public enum dl: HTMLTagDefinition, HTMLTextTag { public static var name: String { "dl" } }
    public enum dt: HTMLTagDefinition, HTMLTextTag { public static var name: String { "dt" } }
    public enum dd: HTMLTagDefinition, HTMLTextTag { public static var name: String { "dd" } }
    public enum figure: HTMLTagDefinition, HTMLTextTag { public static var name: String { "figure" } }
    public enum figcaption: HTMLTagDefinition, HTMLTextTag { public static var name: String { "figcaption" } }
    public enum img: HTMLVoidTag, HTMLTrait.Src, HTMLTrait.Alt, HTMLTrait.Dimensions {
        public static var name: String { "img" }
    }
    public enum picture: HTMLTagDefinition, HTMLTextTag { public static var name: String { "picture" } }
    public enum source: HTMLVoidTag, HTMLTrait.Src, HTMLTrait.TypeAttribute {
        public static var name: String { "source" }
    }
    public enum video: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Src, HTMLTrait.Dimensions {
        public static var name: String { "video" }
    }
    public enum audio: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Src { public static var name: String { "audio" } }
    public enum iframe: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Src, HTMLTrait.Name, HTMLTrait.Dimensions {
        public static var name: String { "iframe" }
    }
    public enum canvas: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Dimensions {
        public static var name: String { "canvas" }
    }
    public enum form: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Name, HTMLTrait.FormSubmission, HTMLTrait.Target {
        public static var name: String { "form" }
    }
    public enum input: HTMLVoidTag, HTMLTrait.Name, HTMLTrait.Value, HTMLTrait.TypeAttribute, HTMLTrait.Disabled,
        HTMLTrait.TextInput, HTMLTrait.Required, HTMLTrait.Checkable, HTMLTrait.Alt, HTMLTrait.Src, HTMLTrait
            .Dimensions, HTMLTrait.NumericRange
    { public static var name: String { "input" } }
    public enum textarea: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Name, HTMLTrait.Disabled, HTMLTrait.TextInput,
        HTMLTrait.Required
    { public static var name: String { "textarea" } }
    public enum button: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Name, HTMLTrait.Value, HTMLTrait.TypeAttribute,
        HTMLTrait.Disabled
    { public static var name: String { "button" } }
    public enum select: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Name, HTMLTrait.Disabled, HTMLTrait.Required {
        public static var name: String { "select" }
    }
    public enum option: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Value, HTMLTrait.Disabled, HTMLTrait.Selectable {
        public static var name: String { "option" }
    }
    public enum optgroup: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Disabled {
        public static var name: String { "optgroup" }
    }
    public enum datalist: HTMLTagDefinition, HTMLTextTag { public static var name: String { "datalist" } }
    public enum label: HTMLTagDefinition, HTMLTextTag, HTMLTrait.LabelFor { public static var name: String { "label" } }
    public enum fieldset: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Name, HTMLTrait.Disabled {
        public static var name: String { "fieldset" }
    }
    public enum legend: HTMLTagDefinition, HTMLTextTag { public static var name: String { "legend" } }
    public enum output: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Name, HTMLTrait.LabelFor {
        public static var name: String { "output" }
    }
    public enum progress: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Value, HTMLTrait.NumericRange {
        public static var name: String { "progress" }
    }
    public enum meter: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Value, HTMLTrait.NumericRange {
        public static var name: String { "meter" }
    }
    public enum table: HTMLTagDefinition, HTMLTextTag { public static var name: String { "table" } }
    public enum caption: HTMLTagDefinition, HTMLTextTag { public static var name: String { "caption" } }
    public enum thead: HTMLTagDefinition, HTMLTextTag { public static var name: String { "thead" } }
    public enum tbody: HTMLTagDefinition, HTMLTextTag { public static var name: String { "tbody" } }
    public enum tfoot: HTMLTagDefinition, HTMLTextTag { public static var name: String { "tfoot" } }
    public enum tr: HTMLTagDefinition, HTMLTextTag { public static var name: String { "tr" } }
    public enum th: HTMLTagDefinition, HTMLTextTag, HTMLTrait.TableCell { public static var name: String { "th" } }
    public enum td: HTMLTagDefinition, HTMLTextTag, HTMLTrait.TableCell { public static var name: String { "td" } }
    public enum details: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Openable {
        public static var name: String { "details" }
    }
    public enum summary: HTMLTagDefinition, HTMLTextTag { public static var name: String { "summary" } }
    public enum dialog: HTMLTagDefinition, HTMLTextTag, HTMLTrait.Openable {
        public static var name: String { "dialog" }
    }
    public enum template: HTMLTagDefinition { public static var name: String { "template" } }
}

/// The `<html>` element.
public typealias Html<Child: HTML> = HTMLElement<Tags.html, Child>
/// The `<head>` element.
public typealias Head<Child: HTML> = HTMLElement<Tags.head, Child>
/// The `<body>` element.
public typealias Body<Child: HTML> = HTMLElement<Tags.body, Child>
/// The `<title>` element.
public typealias Title<Child: HTML> = HTMLElement<Tags.title, Child>
/// The `<meta>` element.
public typealias Meta = HTMLVoidElement<Tags.meta>
/// The `<link>` element.
public typealias Link = HTMLVoidElement<Tags.link>
/// The `<base>` element.
public typealias Base = HTMLVoidElement<Tags.base>
/// The `<style>` element.
public typealias Style<Child: HTML> = HTMLElement<Tags.style, Child>
/// The `<script>` element.
public typealias Script<Child: HTML> = HTMLElement<Tags.script, Child>
/// The `<noscript>` element.
public typealias NoScript<Child: HTML> = HTMLElement<Tags.noscript, Child>
/// The `<header>` element.
public typealias Header<Child: HTML> = HTMLElement<Tags.header, Child>
/// The `<footer>` element.
public typealias Footer<Child: HTML> = HTMLElement<Tags.footer, Child>
/// The `<main>` element.
public typealias Main<Child: HTML> = HTMLElement<Tags.main, Child>
/// The `<nav>` element.
public typealias Nav<Child: HTML> = HTMLElement<Tags.nav, Child>
/// The `<section>` element.
public typealias Section<Child: HTML> = HTMLElement<Tags.section, Child>
/// The `<article>` element.
public typealias Article<Child: HTML> = HTMLElement<Tags.article, Child>
/// The `<aside>` element.
public typealias Aside<Child: HTML> = HTMLElement<Tags.aside, Child>
/// The `<address>` element.
public typealias Address<Child: HTML> = HTMLElement<Tags.address, Child>
/// The `<div>` element.
public typealias Div<Child: HTML> = HTMLElement<Tags.div, Child>
/// The `<span>` element.
public typealias Span<Child: HTML> = HTMLElement<Tags.span, Child>
/// The `<p>` element.
public typealias P<Child: HTML> = HTMLElement<Tags.p, Child>
/// The `<h1>` element.
public typealias H1<Child: HTML> = HTMLElement<Tags.h1, Child>
/// The `<h2>` element.
public typealias H2<Child: HTML> = HTMLElement<Tags.h2, Child>
/// The `<h3>` element.
public typealias H3<Child: HTML> = HTMLElement<Tags.h3, Child>
/// The `<h4>` element.
public typealias H4<Child: HTML> = HTMLElement<Tags.h4, Child>
/// The `<h5>` element.
public typealias H5<Child: HTML> = HTMLElement<Tags.h5, Child>
/// The `<h6>` element.
public typealias H6<Child: HTML> = HTMLElement<Tags.h6, Child>
/// The `<a>` element.
public typealias A<Child: HTML> = HTMLElement<Tags.a, Child>
/// The `<strong>` element.
public typealias Strong<Child: HTML> = HTMLElement<Tags.strong, Child>
/// The `<em>` element.
public typealias Em<Child: HTML> = HTMLElement<Tags.em, Child>
/// The `<b>` element.
public typealias B<Child: HTML> = HTMLElement<Tags.b, Child>
/// The `<i>` element.
public typealias I<Child: HTML> = HTMLElement<Tags.i, Child>
/// The `<small>` element.
public typealias Small<Child: HTML> = HTMLElement<Tags.small, Child>
/// The `<mark>` element.
public typealias Mark<Child: HTML> = HTMLElement<Tags.mark, Child>
/// The `<abbr>` element.
public typealias Abbr<Child: HTML> = HTMLElement<Tags.abbr, Child>
/// The `<sub>` element.
public typealias Sub<Child: HTML> = HTMLElement<Tags.sub, Child>
/// The `<sup>` element.
public typealias Sup<Child: HTML> = HTMLElement<Tags.sup, Child>
/// The `<kbd>` element.
public typealias Kbd<Child: HTML> = HTMLElement<Tags.kbd, Child>
/// The `<code>` element.
public typealias Code<Child: HTML> = HTMLElement<Tags.code, Child>
/// The `<pre>` element.
public typealias Pre<Child: HTML> = HTMLElement<Tags.pre, Child>
/// The `<blockquote>` element.
public typealias Blockquote<Child: HTML> = HTMLElement<Tags.blockquote, Child>
/// The `<time>` element.
public typealias Time<Child: HTML> = HTMLElement<Tags.time, Child>
/// The `<br>` element.
public typealias Br = HTMLVoidElement<Tags.br>
/// The `<hr>` element.
public typealias Hr = HTMLVoidElement<Tags.hr>
/// The `<wbr>` element.
public typealias Wbr = HTMLVoidElement<Tags.wbr>
/// The `<ul>` element.
public typealias Ul<Child: HTML> = HTMLElement<Tags.ul, Child>
/// The `<ol>` element.
public typealias Ol<Child: HTML> = HTMLElement<Tags.ol, Child>
/// The `<li>` element.
public typealias Li<Child: HTML> = HTMLElement<Tags.li, Child>
/// The `<dl>` element.
public typealias Dl<Child: HTML> = HTMLElement<Tags.dl, Child>
/// The `<dt>` element.
public typealias Dt<Child: HTML> = HTMLElement<Tags.dt, Child>
/// The `<dd>` element.
public typealias Dd<Child: HTML> = HTMLElement<Tags.dd, Child>
/// The `<figure>` element.
public typealias Figure<Child: HTML> = HTMLElement<Tags.figure, Child>
/// The `<figcaption>` element.
public typealias Figcaption<Child: HTML> = HTMLElement<Tags.figcaption, Child>
/// The `<img>` element.
public typealias Img = HTMLVoidElement<Tags.img>
/// The `<picture>` element.
public typealias Picture<Child: HTML> = HTMLElement<Tags.picture, Child>
/// The `<source>` element.
public typealias Source = HTMLVoidElement<Tags.source>
/// The `<video>` element.
public typealias Video<Child: HTML> = HTMLElement<Tags.video, Child>
/// The `<audio>` element.
public typealias Audio<Child: HTML> = HTMLElement<Tags.audio, Child>
/// The `<iframe>` element.
public typealias Iframe<Child: HTML> = HTMLElement<Tags.iframe, Child>
/// The `<canvas>` element.
public typealias Canvas<Child: HTML> = HTMLElement<Tags.canvas, Child>
/// The `<form>` element.
public typealias Form<Child: HTML> = HTMLElement<Tags.form, Child>
/// The `<input>` element.
public typealias Input = HTMLVoidElement<Tags.input>
/// The `<textarea>` element.
public typealias Textarea<Child: HTML> = HTMLElement<Tags.textarea, Child>
/// The `<button>` element.
public typealias Button<Child: HTML> = HTMLElement<Tags.button, Child>
/// The `<select>` element.
public typealias Select<Child: HTML> = HTMLElement<Tags.select, Child>
/// The `<option>` element.
public typealias Option<Child: HTML> = HTMLElement<Tags.option, Child>
/// The `<optgroup>` element.
public typealias Optgroup<Child: HTML> = HTMLElement<Tags.optgroup, Child>
/// The `<datalist>` element.
public typealias Datalist<Child: HTML> = HTMLElement<Tags.datalist, Child>
/// The `<label>` element.
public typealias Label<Child: HTML> = HTMLElement<Tags.label, Child>
/// The `<fieldset>` element.
public typealias Fieldset<Child: HTML> = HTMLElement<Tags.fieldset, Child>
/// The `<legend>` element.
public typealias Legend<Child: HTML> = HTMLElement<Tags.legend, Child>
/// The `<output>` element.
public typealias Output<Child: HTML> = HTMLElement<Tags.output, Child>
/// The `<progress>` element.
public typealias Progress<Child: HTML> = HTMLElement<Tags.progress, Child>
/// The `<meter>` element.
public typealias Meter<Child: HTML> = HTMLElement<Tags.meter, Child>
/// The `<table>` element.
public typealias Table<Child: HTML> = HTMLElement<Tags.table, Child>
/// The `<caption>` element.
public typealias Caption<Child: HTML> = HTMLElement<Tags.caption, Child>
/// The `<thead>` element.
public typealias Thead<Child: HTML> = HTMLElement<Tags.thead, Child>
/// The `<tbody>` element.
public typealias Tbody<Child: HTML> = HTMLElement<Tags.tbody, Child>
/// The `<tfoot>` element.
public typealias Tfoot<Child: HTML> = HTMLElement<Tags.tfoot, Child>
/// The `<tr>` element.
public typealias Tr<Child: HTML> = HTMLElement<Tags.tr, Child>
/// The `<th>` element.
public typealias Th<Child: HTML> = HTMLElement<Tags.th, Child>
/// The `<td>` element.
public typealias Td<Child: HTML> = HTMLElement<Tags.td, Child>
/// The `<details>` element.
public typealias Details<Child: HTML> = HTMLElement<Tags.details, Child>
/// The `<summary>` element.
public typealias Summary<Child: HTML> = HTMLElement<Tags.summary, Child>
/// The `<dialog>` element.
public typealias Dialog<Child: HTML> = HTMLElement<Tags.dialog, Child>
/// The `<template>` element.
public typealias Template<Child: HTML> = HTMLElement<Tags.template, Child>
