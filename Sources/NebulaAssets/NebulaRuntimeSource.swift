// Nebula's own script, written by hand. It keeps the CSS rules Nebula generates in
// one `<style>` in `<head>`, once each: the rules that htmx and Live fragments carry
// in `<style data-nebula-styles>`, and the rules in the `<head>` of whole pages that
// htmx swaps part of, as a `NavigationLink` does.

extension NebulaAssets {
    static let nebulaRuntimeSource = #"""
        (() => {
          const seen = new Set();
          let sheet = null;
          function ensureSheet() {
            if (sheet) return;
            sheet = document.getElementById("nebula-styles");
            if (!sheet) {
              sheet = document.createElement("style");
              sheet.id = "nebula-styles";
              document.head.appendChild(sheet);
            }
            for (const rule of sheet.textContent.split("\n")) if (rule) seen.add(rule);
          }
          function add(text) {
            for (const rule of text.split("\n")) {
              if (rule && !seen.has(rule)) {
                seen.add(rule);
                sheet.appendChild(document.createTextNode("\n" + rule));
              }
            }
          }
          function collect() {
            ensureSheet();
            for (const style of document.querySelectorAll("style[data-nebula-styles]")) {
              add(style.textContent);
              style.remove();
            }
          }
          function fromResponse(event) {
            const html = event.detail && event.detail.serverResponse;
            if (typeof html !== "string") return;
            const match = html.match(/<style id="nebula-styles">([\s\S]*?)<\/style>/);
            if (match) {
              ensureSheet();
              add(match[1]);
            }
          }
          document.addEventListener("htmx:beforeSwap", fromResponse);
          document.addEventListener("htmx:historyCacheMissLoad", fromResponse);
          document.addEventListener("htmx:load", collect);
          document.addEventListener("htmx:afterSettle", collect);
          if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", collect);
          else collect();
        })();
        """#
}
