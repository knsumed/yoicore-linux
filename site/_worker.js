// The site itself: serves site/ of the branch main, so a push is all it takes
// to publish a page. Deployed once on Cloudflare Pages (docs/publishing.md).
const BASE = "https://raw.githubusercontent.com/knsumed/yoicore-linux/main/site/";
const TYPES = { html: "text/html", css: "text/css", svg: "image/svg+xml" };

export default {
  async fetch(request) {
    if (request.method !== "GET" && request.method !== "HEAD") return new Response("Method not allowed", { status: 405 });
    let name = new URL(request.url).pathname.replace(/^\/|\/$/g, "") || "index";
    if (!/^[a-z]+(\.(html|css|svg))?$/.test(name)) return new Response("Not found", { status: 404 });
    if (!name.includes(".")) name += ".html";
    const file = await fetch(BASE + name, { cf: { cacheTtlByStatus: { "200-299": 300, "404": 60, "500-599": 0 } } });
    if (!file.ok) return new Response(file.status === 404 ? "Not found" : "Try again in a minute", { status: file.status === 404 ? 404 : 502 });
    return new Response(file.body, {
      headers: {
        "content-type": TYPES[name.split(".")[1]] + "; charset=utf-8",
        "cache-control": "public, max-age=300",
        "x-content-type-options": "nosniff",
      },
    });
  },
};
