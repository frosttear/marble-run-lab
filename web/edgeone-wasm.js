// EdgeOne stores the compressed bytes as a static file. Give Godot the
// original WebAssembly response after decompressing it in the browser.
const originalFetch = window.fetch.bind(window);
const wasmUrl = new URL("index.wasm", document.baseURI);
const compressedWasmUrl = new URL(document.currentScript.dataset.wasm, document.baseURI);
window.fetch = async (input, options) => {
  const url = new URL(input instanceof Request ? input.url : input, document.baseURI);
  if (url.origin !== wasmUrl.origin || url.pathname !== wasmUrl.pathname) {
    return originalFetch(input, options);
  }

  const compressed = await originalFetch(compressedWasmUrl, options);
  if (!compressed.ok || !compressed.body) {
    throw new Error("WebAssembly download failed: " + compressed.status);
  }

  return new Response(compressed.body.pipeThrough(new DecompressionStream("gzip")), {
    headers: { "Content-Type": "application/wasm" },
  });
};
