// ============================================================================
// Omi OS — Local Interactive Desktop Preview Server (Node.js, zero npm deps)
// Serves the faithful 60fps Omi OS (Hyprland + Quickshell) interactive testbed
// and exposes live read access to real dotfiles/ inside File Explorer & Kitty!
// ============================================================================
const http = require("http");
const fs = require("fs");
const path = require("path");

const PORT = Number(process.env.PORT || 4173);
const PREVIEW_DIR = __dirname;
const REPO_ROOT = path.resolve(__dirname, "..");

const MIME = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "application/javascript; charset=utf-8",
  ".svg": "image/svg+xml",
  ".json": "application/json; charset=utf-8",
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg"
};

function listRepoFiles(dir, prefix = "") {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.name === ".git" || entry.name === "build" || entry.name === "out") continue;
    const rel = prefix ? `${prefix}/${entry.name}` : entry.name;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      out.push({ path: rel, type: "dir" });
      out.push(...listRepoFiles(full, rel));
    } else {
      const stat = fs.statSync(full);
      out.push({ path: rel, type: "file", size: stat.size });
    }
  }
  return out;
}

const server = http.createServer((req, res) => {
  const urlObj = new URL(req.url, `http://${req.headers.host || "localhost"}`);
  const pathname = urlObj.pathname;

  // API 1: List real Omi OS repository files for Thunar File Explorer & Kitty
  if (pathname === "/api/files") {
    res.writeHead(200, { "Content-Type": MIME[".json"] });
    res.end(JSON.stringify(listRepoFiles(REPO_ROOT)));
    return;
  }

  // API 2: Read a real Omi OS dotfile/script
  if (pathname === "/api/file") {
    const reqRel = urlObj.searchParams.get("path") || "dotfiles/hypr/hyprland.conf";
    const resolved = path.resolve(REPO_ROOT, reqRel);
    if (!resolved.startsWith(REPO_ROOT) || !fs.existsSync(resolved) || fs.statSync(resolved).isDirectory()) {
      res.writeHead(404, { "Content-Type": "text/plain; charset=utf-8" });
      res.end("File not found");
      return;
    }
    res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
    res.end(fs.readFileSync(resolved, "utf8"));
    return;
  }

  // Serve bundled wallpapers directly from dotfiles/hypr/wallpapers/
  if (pathname.startsWith("/wallpapers/")) {
    const wallName = path.basename(pathname);
    const wallPath = path.join(REPO_ROOT, "dotfiles", "hypr", "wallpapers", wallName);
    if (fs.existsSync(wallPath)) {
      const ext = path.extname(wallPath).toLowerCase();
      res.writeHead(200, { "Content-Type": MIME[ext] || "image/png" });
      res.end(fs.readFileSync(wallPath));
      return;
    }
  }

  // Static preview assets
  const safeRel = pathname === "/" ? "index.html" : pathname.replace(/^\/+/, "");
  const filePath = path.resolve(PREVIEW_DIR, safeRel);
  if (!filePath.startsWith(PREVIEW_DIR) || !fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
    res.writeHead(404, { "Content-Type": "text/plain; charset=utf-8" });
    res.end("Not found");
    return;
  }

  const ext = path.extname(filePath).toLowerCase();
  res.writeHead(200, { "Content-Type": MIME[ext] || "application/octet-stream" });
  res.end(fs.readFileSync(filePath));
});

server.listen(PORT, "127.0.0.1", () => {
  console.log(`[Omi OS Preview] Live at http://localhost:${PORT}`);
});
