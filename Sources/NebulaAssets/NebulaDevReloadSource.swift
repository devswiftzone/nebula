// The dev reload script, written by hand. It keeps a server-sent events connection
// to the server and reloads the page when a different server process answers. See
// `DevReload`.

extension NebulaAssets {
    static let nebulaDevReloadSource = #"""
        (() => {
          const script = document.currentScript;
          const path = (script && script.dataset.path) || "/_nebula/dev-reload";
          let boot = null;
          function connect() {
            const source = new EventSource(path);
            source.addEventListener("nebula-boot", (event) => {
              if (boot === null) boot = event.data;
              else if (event.data !== boot) location.reload();
            });
            // The browser reconnects by itself while the server is down. It gives up
            // only on an answer that is not an event stream, such as a proxy's 502:
            // then retry, but only once a server has answered, so a page served
            // without the route stops after one failed connection.
            source.addEventListener("error", () => {
              if (source.readyState === EventSource.CLOSED && boot !== null) {
                setTimeout(connect, 500);
              }
            });
          }
          connect();
        })();
        """#
}
