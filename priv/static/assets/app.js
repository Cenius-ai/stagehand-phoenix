// Stagehand client: LiveView socket bootstrap.
// Served from this origin; the CSP is `script-src 'self'` with no inline script.
(function () {
  const csrfMeta = document.querySelector("meta[name='csrf-token']");
  const csrfToken = csrfMeta ? csrfMeta.getAttribute("content") : null;

  const liveSocket = new window.LiveView.LiveSocket("/live", window.Phoenix.Socket, {
    params: { _csrf_token: csrfToken },
    hooks: {
      // Keeps the cue-list scroller pinned to the active cue during a run.
      ScrollToCurrent: {
        mounted() {
          this.scrollIntoView();
        },
        updated() {
          this.scrollIntoView();
        },
        scrollIntoView() {
          if (this.el.dataset.current === "true") {
            this.el.scrollIntoView({ block: "nearest" });
          }
        },
      },
    },
  });

  liveSocket.connect();
  window.liveSocket = liveSocket;
})();
