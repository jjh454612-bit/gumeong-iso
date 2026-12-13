// web 폴더(고도 웹 빌드)를 내 컴퓨터에서 열어 보는 작은 서버. 사용: node tools/serve_web.js [포트]
const http = require("http"), fs = require("fs"), path = require("path");
const root = path.join(__dirname, "..", "web"), port = +(process.argv[2] || 8771);
const types = { ".html": "text/html", ".js": "application/javascript", ".wasm": "application/wasm", ".pck": "application/octet-stream", ".png": "image/png" };
http.createServer((q, s) => {
  const f = path.join(root, decodeURIComponent(q.url.split("?")[0]) === "/" ? "index.html" : decodeURIComponent(q.url.split("?")[0]));
  if (!f.startsWith(root)) { s.writeHead(403); return s.end(); }
  fs.readFile(f, (e, d) => {
    if (e) { s.writeHead(404); return s.end("없음"); }
    s.writeHead(200, { "Content-Type": types[path.extname(f)] || "application/octet-stream",
      "Cross-Origin-Opener-Policy": "same-origin", "Cross-Origin-Embedder-Policy": "require-corp", "Cache-Control": "no-store" });
    s.end(d);
  });
}).listen(port, "0.0.0.0", () => console.log("웹 빌드 서버 준비: http://localhost:" + port));
