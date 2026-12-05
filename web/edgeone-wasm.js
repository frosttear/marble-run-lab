// Serve the content-addressed compressed engine as a WebAssembly response.
const originalFetch = window.fetch.bind(window);
const wasmUrl = new URL("index.wasm", document.baseURI);
const compressedWasmUrl = new URL(document.currentScript.dataset.wasm, document.baseURI);
const useBrowserCache = document.currentScript.dataset.cache === "true";

async function fetchCompressedEngine(options) {
  let cache;
  if (useBrowserCache) {
    // GitHub Pages controls its own HTTP cache lifetime. Keep an independent
    // browser cache for this immutable URL, with normal fetch as a fallback.
    try {
      cache = await window.caches.open("yangyang-wasm-v1");
      const match = await cache.match(compressedWasmUrl);
      if (match) return match;
    } catch {
      cache = undefined;
    }
  }

  const response = await originalFetch(compressedWasmUrl, options);
  if (cache && response.ok) {
    cache.put(compressedWasmUrl, response.clone()).catch(() => {});
  }
  return response;
}

window.fetch = async (input, options) => {
  const url = new URL(input instanceof Request ? input.url : input, document.baseURI);
  if (url.origin !== wasmUrl.origin || url.pathname !== wasmUrl.pathname) {
    return originalFetch(input, options);
  }

  if (useBrowserCache && typeof DecompressionStream === "undefined") {
    return originalFetch(input, options);
  }
  const compressed = await fetchCompressedEngine(options);
  if (!compressed.ok || !compressed.body) {
    throw new Error("WebAssembly download failed: " + compressed.status);
  }

  return new Response(compressed.body.pipeThrough(new DecompressionStream("gzip")), {
    headers: { "Content-Type": "application/wasm" },
  });
};
