// Nebula's own script, written by hand. It moves the CSS rules that htmx and Live
// fragments carry into one `<style>` in `<head>`, once each, so a region that is
// replaced again and again does not pile up `<style>` elements.

extension NebulaAssets {
    static let nebulaRuntimeSource = #"""
        (() => {
          const seen = new Set();
          let sheet = null;
          function collect() {
            if (!sheet) {
              sheet = document.getElementById("nebula-styles");
              if (!sheet) {
                sheet = document.createElement("style");
                sheet.id = "nebula-styles";
                document.head.appendChild(sheet);
              }
              for (const rule of sheet.textContent.split("\n")) if (rule) seen.add(rule);
            }
            for (const style of document.querySelectorAll("style[data-nebula-styles]")) {
              for (const rule of style.textContent.split("\n")) {
                if (rule && !seen.has(rule)) {
                  seen.add(rule);
                  sheet.appendChild(document.createTextNode("\n" + rule));
                }
              }
              style.remove();
            }
          }
          document.addEventListener("htmx:load", collect);
          document.addEventListener("htmx:afterSettle", collect);
          if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", collect);
          else collect();
        })();
        """#
}
