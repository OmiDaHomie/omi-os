// ============================================================================
// Omi OS — Interactive Desktop Controller (Reference-Matched Dark Glass UI)
// ============================================================================

const state = {
  workspace: 1,
  floatingMode: true,
  wifi: true,
  bt: true,
  nightLight: false,
  volume: 68,
  muted: false,
  brightness: 95,
  playing: true,
  trackIdx: 0,
  zSeq: 45,
  focusedId: null,
  windows: [],
  repoFiles: [],
  spark1: [30, 27, 29, 14, 26, 21, 28, 16, 25, 23, 27, 19],
  spark2: [62, 60, 63, 58, 61, 59, 62, 60, 61, 59, 62, 60]
};

const TRACKS = ["Rust Horizon", "Obsidian Contours", "Copper Drift"];

const APPS = [
  { id: "act-update",     name: "Safe System Update",           sub: "Arch News RSS check + Btrfs snapshot + yay -Syu", kw: "update system upgrade pacman yay", badge: "Safety" },
  { id: "act-screenshot", name: "Take Annotated Screenshot",    sub: "Capture region & annotate with Satty (Super+Shift+S)", kw: "screenshot snip capture satty print", badge: "Action" },
  { id: "act-record",     name: "Record Screen (Start / Stop)", sub: "Save MP4 screen recording via wf-recorder", kw: "record screen video capture", badge: "Action" },
  { id: "act-reset",      name: "Reset Desktop Layout & Config",sub: "Backup ~/.config and restore pristine Omi defaults", kw: "reset layout config ui restore", badge: "Safety" },
  { id: "act-snapshot",   name: "Create Manual Btrfs Snapshot", sub: "Add instant bootable recovery point to GRUB", kw: "snapshot backup btrfs rollback", badge: "Safety" },
  { id: "act-displays",   name: "Display & Monitor Settings",   sub: "Arrange monitors visually (nwg-displays)", kw: "display settings monitor scale", badge: "Action" },
  { id: "act-bt",         name: "Bluetooth Devices",            sub: "Toggle Bluetooth or open device pairing", kw: "bluetooth headphones pair", badge: "Action" },
  { id: "act-welcome",    name: "First-Boot Welcome Wizard",    sub: "3-step style, starter app bundles & 30-sec tour", kw: "welcome wizard tour onboarding", badge: "Guide" },
  { id: "store",          name: "Omi App Store",                sub: "Install Steam, Discord, Spotify, OBS & more (bauh / Flatpak)", kw: "store apps install steam games flatpak aur bauh", badge: "Store" },
  { id: "kitty",          name: "Kitty Terminal",               sub: "Acrylic terminal · Zsh Plain-English Error Helper", kw: "terminal shell zsh", badge: "App" },
  { id: "firefox",        name: "Mozilla Firefox",              sub: "Fast privacy-first Wayland web browser", kw: "browser web internet", badge: "App" },
  { id: "dolphin",        name: "Dolphin File Manager",         sub: "Browse ~/omi-os/dotfiles, drives & trash", kw: "files explorer folder dolphin", badge: "App" },
  { id: "dash",           name: "Dashboard & Safety Hub",       sub: "System rings, updates, snapshots & studio", kw: "dashboard control center settings", badge: "App" }
];

const ARCH_ASCII = [
  "       /\\       ",
  "      /  \\      ",
  "     /\\   \\     ",
  "    /      \\    ",
  "   /   ,,   \\   ",
  "  /   |  |  -\\  ",
  " /_-''    ''-_\\ "
].join("\n");

// ----------------------------------------------------------------------------
// Boot
// ----------------------------------------------------------------------------
async function init() {
  try {
    const res = await fetch("/api/files");
    state.repoFiles = await res.json();
  } catch (_) {
    state.repoFiles = [];
  }

  wireTopBar();
  wireDashboard();
  wireDockAndMenus();
  enableDockReordering();
  renderMiniCalendar();
  updateClock();
  setInterval(updateClock, 15000);
  setInterval(tickTelemetry, 2000);

  // Spawn initial bottom-left floating Kitty window matching the reference layout
  spawnWindow("kitty", {
    x: 22,
    y: Math.max(200, window.innerHeight - 466),
    w: 416,
    h: 382
  });
}

// ----------------------------------------------------------------------------
// Window Manager (Floating + Auto-Tile + Traffic Lights + 8-Edge Resize)
// ----------------------------------------------------------------------------
let winIdSeq = 0;

function spawnWindow(type, customRect) {
  const id = "w-" + (++winIdSeq);
  const titles = {
    kitty:   "omi@omios:~",
    firefox: "Mozilla Firefox",
    dolphin: "~/omi-os/dotfiles — Dolphin",
    store:   "Omi App Store — Arch · AUR · Flatpak",
    code:    "hyprland.conf — Code",
    browser: "Mozilla Firefox"
  };

  const defaultW = type === "firefox" ? 660 : (type === "dolphin" || type === "store" ? 760 : 560);
  const defaultH = type === "firefox" ? 440 : (type === "dolphin" || type === "store" ? 480 : 390);

  const w = {
    id,
    type,
    ws: state.workspace,
    title: titles[type] || "Window",
    floating: state.floatingMode,
    minimized: false,
    maximized: false,
    x: customRect ? customRect.x : 130 + (winIdSeq % 4) * 32,
    y: customRect ? customRect.y : 72 + (winIdSeq % 4) * 26,
    w: customRect ? customRect.w : defaultW,
    h: customRect ? customRect.h : defaultH,
    gap: 10
  };

  state.windows.push(w);
  mountWindow(w);
  focusWindow(w.id);
  applyLayout();
}

function mountWindow(w) {
  const host = document.getElementById("windows-layer");
  const el = document.createElement("section");
  el.className = "omi-window";
  el.id = w.id;

  el.innerHTML = `
    <div class="win-bar">
      <span class="win-bar-title">${w.title}</span>
      <div class="win-dots">
        <button class="tl-dot tl-min" data-act="min" title="Minimize to Dock"></button>
        <button class="tl-dot tl-max" data-act="max" title="Maximize / Restore"></button>
        <button class="tl-dot tl-close" data-act="close" title="Close"></button>
      </div>
    </div>
    <div class="win-content">${renderWindowBody(w)}</div>
    <div class="rh rh-n" data-d="n"></div><div class="rh rh-s" data-d="s"></div>
    <div class="rh rh-w" data-d="w"></div><div class="rh rh-e" data-d="e"></div>
    <div class="rh rh-nw" data-d="nw"></div><div class="rh rh-ne" data-d="ne"></div>
    <div class="rh rh-sw" data-d="sw"></div><div class="rh rh-se" data-d="se"></div>
  `;

  // Click-to-focus (follow_mouse = 2)
  el.addEventListener("mousedown", () => focusWindow(w.id));

  el.querySelectorAll("[data-act]").forEach(btn => {
    btn.addEventListener("mousedown", e => e.stopPropagation());
    btn.addEventListener("click", e => {
      e.stopPropagation();
      const a = btn.dataset.act;
      if (a === "min") { w.minimized = true; applyLayout(); }
      if (a === "max") { w.maximized = !w.maximized; applyLayout(); }
      if (a === "close") closeWindow(w.id);
    });
  });

  const bar = el.querySelector(".win-bar");
  bar.addEventListener("dblclick", () => { w.maximized = !w.maximized; applyLayout(); });
  bar.addEventListener("mousedown", e => beginDrag(e, w));

  el.querySelectorAll(".rh").forEach(h => {
    h.addEventListener("mousedown", e => beginResize(e, w, h.dataset.d));
  });

  host.appendChild(el);
  attachAppLogic(w, el);
}

function renderWindowBody(w) {
  if (w.type === "kitty") {
    return `
      <div class="kitty-body" onclick="this.querySelector('input').focus()">
        <div class="ff-cmd">fastfetch</div>
        <div class="ff-row">
          <pre class="ff-logo">${ARCH_ASCII}</pre>
          <div class="ff-info">
            <div><span>OS:</span> Omi OS (Arch Linux x86_64)</div>
            <div><span>Kernel:</span> 6.12.8-arch1-1-omi</div>
            <div><span>WM:</span> Hyprland (Wayland v0.54)</div>
            <div><span>Shell:</span> zsh (Omi Shell)</div>
            <div><span>Memory:</span> 4.2 GiB / 64.0 GiB</div>
            <div><span>Theme:</span> Omi-Dark-Glass [GTK3/4]</div>
          </div>
        </div>
        <pre class="conf-snippet"><span class="conf-path">~/.config/hypr/hyprland.conf</span>
input {
    follow_mouse = 2
    sensitivity = 0.0
}

general {
    resize_on_border = true
    gaps_in = 6
}</pre>
        <div class="kitty-out"></div>
        <div class="kitty-prompt-row">
          <span style="color:var(--coral-bright);font-weight:600">❯</span>
          <input class="kitty-input" type="text" spellcheck="false" placeholder="ls, cat look.conf, clear…" />
        </div>
      </div>`;
  }

  if (w.type === "dolphin") {
    return `
      <div class="dol-wrap">
        <div class="dol-toolbar">
          <div class="dol-tb-grp">
            <button class="dol-tb-btn" data-dact="back" title="Back">‹</button>
            <button class="dol-tb-btn" data-dact="up" title="Up">↑</button>
            <button class="dol-tb-btn active" data-dact="grid" title="Icons View">⊞</button>
            <button class="dol-tb-btn" data-dact="list" title="Details View">☰</button>
          </div>
          <div class="dol-tb-grp">
            <button class="dol-tb-btn" data-dact="info" title="Toggle Information Panel">Info</button>
          </div>
        </div>
        <div class="dol-body">
          <div class="dol-places">
            <div class="dol-sec-hdr">Places</div>
            <button class="dol-place-btn active" data-loc="home">Home</button>
            <button class="dol-place-btn" data-loc="dotfiles/hypr">hypr</button>
            <button class="dol-place-btn" data-loc="dotfiles/quickshell">quickshell</button>
            <button class="dol-place-btn" data-loc="dotfiles/zsh">zsh</button>
            <button class="dol-place-btn" data-loc="scripts">scripts</button>
            <button class="dol-place-btn" data-loc="archiso">archiso</button>
            <button class="dol-place-btn" data-loc="trash">Trash</button>
            <div class="dol-sec-hdr">Devices</div>
            <button class="dol-place-btn" data-loc="home">Omi NVMe (512 GiB)</button>
            <button class="dol-place-btn" data-loc="archiso">Btrfs Snapshots</button>
          </div>
          <div class="dol-center">
            <div class="dol-crumb">› Home</div>
            <div class="dol-grid-box"></div>
          </div>
          <div class="dol-info">
            <div class="dol-info-icon"></div>
            <strong class="dol-info-name" style="font-size:12px">Home</strong>
            <div class="dol-info-meta">
              <span>Type:</span><span class="di-type">Folder</span>
              <span>Size:</span><span class="di-size">9 items</span>
              <span>Modified:</span><span>Today</span>
            </div>
          </div>
        </div>
        <div class="dol-status">
          <span class="dol-count">8 folders, 1 file</span>
          <input class="omi-slider dol-zoom" type="range" min="32" max="62" value="44" style="width:90px;--pct:40%" />
          <span>316.9 GiB free</span>
        </div>
      </div>`;
  }

  if (w.type === "store") {
    return `
      <div style="display:flex;flex-direction:column;height:100%;padding:14px 16px;gap:12px;">
        <div style="display:flex;align-items:center;justify-content:space-between;gap:10px;">
          <div style="display:flex;gap:6px;flex-wrap:wrap;" class="store-cats">
            <button class="toggle-pill active" data-cat="All" style="height:27px;padding:0 11px;">All</button>
            <button class="toggle-pill" data-cat="Gaming" style="height:27px;padding:0 11px;">Gaming</button>
            <button class="toggle-pill" data-cat="Social" style="height:27px;padding:0 11px;">Social</button>
            <button class="toggle-pill" data-cat="Creative" style="height:27px;padding:0 11px;">Creative</button>
            <button class="toggle-pill" data-cat="Dev" style="height:27px;padding:0 11px;">Dev</button>
          </div>
          <input class="ff-urlbar store-search" type="text" placeholder="Search Steam, Discord, Spotify…" style="max-width:210px;" />
        </div>
        <div class="store-grid" style="flex:1;overflow-y:auto;display:grid;grid-template-columns:repeat(2,1fr);gap:10px;align-content:start;"></div>
      </div>`;
  }

  if (w.type === "firefox" || w.type === "browser") {
    return `
      <div class="ff-browser">
        <div class="ff-tabs">
          <button class="ff-tab active" data-page="home">Firefox Home</button>
          <button class="ff-tab" data-page="arch">Arch Linux</button>
          <button class="ff-tab" data-page="hypr">Hyprland Wiki</button>
        </div>
        <div class="ff-toolbar">
          <span style="color:var(--text-sub);font-size:13px;padding:0 4px">← → ↻</span>
          <input class="ff-urlbar" type="text" value="https://start.duckduckgo.com" spellcheck="false" />
        </div>
        <div class="ff-viewport"></div>
      </div>`;
  }

  return `<div></div>`;
}

function attachAppLogic(w, el) {
  if (w.type === "kitty") {
    const inp = el.querySelector(".kitty-input");
    const out = el.querySelector(".kitty-out");
    inp.addEventListener("keydown", async e => {
      if (e.key !== "Enter") return;
      const cmd = inp.value.trim();
      inp.value = "";
      if (!cmd) return;
      if (cmd === "clear") { out.innerHTML = ""; return; }
      let resp = "";
      if (cmd === "ls") resp = "hypr/  quickshell/  kitty/  fastfetch/  rofi/  gtk-3.0/  gtk-4.0/";
      else if (cmd === "help") resp = "Commands: ls, cat <filename>, clear";
      else if (cmd.startsWith("cat ")) {
        const name = cmd.slice(4).trim();
        const found = state.repoFiles.find(f => f.type === "file" && (f.path === name || f.path.endsWith("/" + name)));
        resp = found
          ? (await (await fetch("/api/file?path=" + encodeURIComponent(found.path))).text()).slice(0, 1400)
          : `cat: ${name}: file not found`;
      } else {
        resp = `zsh: executed '${cmd}'`;
      }
      const block = document.createElement("pre");
      block.style.cssText = "margin:8px 0 0;white-space:pre-wrap;color:#AEB7C8;";
      block.textContent = `❯ ${cmd}\n${resp}`;
      out.appendChild(block);
      el.querySelector(".win-content").scrollTop = 99999;
    });
  }

  if (w.type === "store") {
    const grid = el.querySelector(".store-grid");
    const search = el.querySelector(".store-search");
    let activeCat = "All";

    const renderStore = () => {
      const q = search.value.trim().toLowerCase();
      const items = STORE_CATALOG.filter(a =>
        (activeCat === "All" || a.cat === activeCat) &&
        (!q || a.name.toLowerCase().includes(q) || a.desc.toLowerCase().includes(q) || a.pkg.includes(q))
      );
      grid.innerHTML = items.map(a => {
        const isInst = installedApps.some(x => x.id === a.id);
        return `
          <div class="br-card" style="padding:11px 12px;display:flex;flex-direction:column;justify-content:space-between;gap:8px;">
            <div style="display:flex;justify-content:space-between;align-items:flex-start;gap:8px;">
              <div>
                <strong style="font-size:12.5px;color:#FFFFFF">${a.name}</strong>
                <div style="font-size:10.5px;color:var(--text-sub);margin-top:2px;">${a.desc}</div>
              </div>
              <span style="font-size:9.5px;padding:2px 6px;border-radius:4px;background:rgba(255,255,255,0.06);color:var(--coral-bright);white-space:nowrap">${a.src}</span>
            </div>
            <div style="display:flex;justify-content:space-between;align-items:center;">
              <small style="color:var(--text-dim)">${a.pkg} · ${a.size}</small>
              <button class="toggle-pill ${isInst ? '' : 'active'}" style="height:26px;padding:0 12px;" data-sid="${a.id}">${isInst ? 'Installed ✓' : 'Install'}</button>
            </div>
          </div>`;
      }).join("");

      grid.querySelectorAll("[data-sid]").forEach(btn => {
        btn.onclick = () => {
          const app = STORE_CATALOG.find(x => x.id === btn.dataset.sid);
          if (!app) return;
          if (installedApps.some(x => x.id === app.id)) {
            showToast(`<strong>${app.name}</strong> is already installed. Use the Trashcan dock icon to uninstall.`);
            return;
          }
          btn.textContent = "Installing…";
          setTimeout(() => {
            installedApps.push({ id: app.id, name: app.name, pkg: app.pkg, size: app.size });
            renderStore();
            showToast(`Installed <strong>${app.name}</strong> via <code>${app.src === 'Flatpak' ? 'flatpak install' : 'yay -S'} ${app.pkg}</code>.`);
          }, 450);
        };
      });
    };

    el.querySelectorAll(".store-cats button").forEach(b => {
      b.onclick = () => {
        el.querySelectorAll(".store-cats button").forEach(x => x.classList.remove("active"));
        b.classList.add("active");
        activeCat = b.dataset.cat;
        renderStore();
      };
    });
    search.oninput = renderStore;
    renderStore();
  }

  if (w.type === "firefox" || w.type === "browser") {
    const vp = el.querySelector(".ff-viewport");
    const urlInput = el.querySelector(".ff-urlbar");
    const pages = {
      home: {
        url: "about:home",
        html: `
          <div style="max-width:480px;margin:18px auto;text-align:center;">
            <div style="font-size:20px;font-weight:700;margin-bottom:6px;color:#FFFFFF;">Mozilla Firefox</div>
            <div style="color:var(--text-sub);font-size:12px;margin-bottom:18px;">Omi OS Dark Glass Edition · Wayland Native</div>
            <input id="ff-search-${w.id}" class="launcher-search" type="text" placeholder="Search with DuckDuckGo or enter address…" style="margin-bottom:16px;" />
            <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:10px;text-align:left;">
              <div class="br-card" style="padding:10px;cursor:pointer" data-go="arch"><strong style="color:var(--coral-bright)">archlinux.org</strong><div style="font-size:11px;color:var(--text-sub)">Packages & ISO docs</div></div>
              <div class="br-card" style="padding:10px;cursor:pointer" data-go="hypr"><strong style="color:var(--coral-bright)">wiki.hypr.land</strong><div style="font-size:11px;color:var(--text-sub)">Window rules & binds</div></div>
              <div class="br-card" style="padding:10px;cursor:pointer" data-ext="https://quickshell.org"><strong style="color:var(--coral-bright)">quickshell.org</strong><div style="font-size:11px;color:var(--text-sub)">Qt6 QML Shell docs</div></div>
            </div>
          </div>`
      },
      arch: {
        url: "https://archlinux.org",
        html: `<strong style="font-size:15px;color:#FFFFFF">Arch Linux — Simple, Lightweight Distribution</strong><p style="color:var(--text-sub);line-height:1.6">Omi OS builds directly on official Arch <code>[core]</code> and <code>[extra]</code> packages (<code>hyprland</code>, <code>quickshell</code>, <code>kitty</code>, <code>thunar</code>, <code>firefox</code>, <code>pipewire</code>) via <code>mkarchiso</code>.</p>`
      },
      hypr: {
        url: "https://wiki.hypr.land/Configuring/Variables/",
        html: `<strong style="font-size:15px;color:#FFFFFF">Hyprland Zero-Friction Variables Active in Omi OS</strong><pre style="margin-top:10px;padding:12px;border-radius:8px;background:#0F1116;border:1px solid var(--hairline);color:#DCE2EE;font-family:'JetBrains Mono',monospace;font-size:11px;">input:follow_mouse = 2\ngeneral:resize_on_border = true\ngeneral:hover_icon_on_border = true\ngeneral:snap:enabled = true</pre>`
      }
    };

    const loadPage = key => {
      const p = pages[key] || pages.home;
      urlInput.value = p.url;
      vp.innerHTML = p.html;
      el.querySelectorAll(".ff-tab").forEach(t => t.classList.toggle("active", t.dataset.page === key));
      vp.querySelectorAll("[data-go]").forEach(card => {
        card.onclick = () => loadPage(card.dataset.go);
      });
      vp.querySelectorAll("[data-ext]").forEach(card => {
        card.onclick = () => {
          urlInput.value = card.dataset.ext;
          vp.innerHTML = `<strong style="color:#FFFFFF">${card.dataset.ext}</strong><p style="color:var(--text-sub)">Ready in live Arch Linux Firefox session.</p>`;
        };
      });
      const sBox = vp.querySelector(`#ff-search-${w.id}`);
      if (sBox) {
        sBox.onkeydown = ev => {
          if (ev.key === "Enter" && sBox.value.trim()) {
            const q = sBox.value.trim();
            urlInput.value = "https://duckduckgo.com/?q=" + encodeURIComponent(q);
            vp.innerHTML = `<div style="color:var(--text-sub);margin-bottom:8px;">DuckDuckGo Search Results for <strong style="color:#FFFFFF">"${q.replace(/</g,"&lt;")}"</strong></div><div class="br-card" style="padding:12px;margin-bottom:8px;"><strong style="color:var(--coral-bright)">Omi OS & Arch Wiki — ${q.replace(/</g,"&lt;")}</strong><div style="font-size:11.5px;color:var(--text-sub);margin-top:4px;">Configured out of the box in ~/omi-os/dotfiles.</div></div>`;
          }
        };
      }
    };

    el.querySelectorAll(".ff-tab").forEach(t => { t.onclick = () => loadPage(t.dataset.page); });
    urlInput.onkeydown = ev => {
      if (ev.key === "Enter") {
        const v = urlInput.value.trim();
        if (v.includes("arch")) loadPage("arch");
        else if (v.includes("hypr")) loadPage("hypr");
        else if (v === "about:home") loadPage("home");
        else {
          vp.innerHTML = `<strong style="color:#FFFFFF">${v.replace(/</g,"&lt;")}</strong><p style="color:var(--text-sub)">Loaded inside Omi OS Firefox preview.</p>`;
        }
      }
    };
    loadPage("home");
  }

  if (w.type === "dolphin") {
    const grid = el.querySelector(".dol-grid-box");
    const crumb = el.querySelector(".dol-crumb");
    const countEl = el.querySelector(".dol-count");
    const infoPane = el.querySelector(".dol-info");
    const infoIcon = el.querySelector(".dol-info-icon");
    const infoName = el.querySelector(".dol-info-name");
    const diType = el.querySelector(".di-type");
    const diSize = el.querySelector(".di-size");
    const zoom = el.querySelector(".dol-zoom");

    let curLoc = "home";
    let iconPx = 44;

    const folderSVG = (sz) => `<svg width="${sz}" height="${sz}" viewBox="0 0 48 48"><path d="M5 12c0-2.2 1.8-4 4-4h10l3.5 4H39c2.2 0 4 1.8 4 4v20c0 2.2-1.8 4-4 4H9c-2.2 0-4-1.8-4-4V12z" fill="#3DAEE9"/><path d="M5 17h38v19c0 2.2-1.8 4-4 4H9c-2.2 0-4-1.8-4-4V17z" fill="#54BBEF"/></svg>`;
    const fileSVG = (sz) => `<svg width="${sz}" height="${sz}" viewBox="0 0 48 48"><path d="M11 6h18l9 9v27H11V6z" fill="#2E3440" stroke="#7D8799" stroke-width="1.8"/><path d="M29 6v9h9" fill="none" stroke="#7D8799" stroke-width="1.8"/><line x1="16" y1="23" x2="32" y2="23" stroke="#E05A36" stroke-width="2"/><line x1="16" y1="29" x2="28" y2="29" stroke="#8E97A8" stroke-width="2"/></svg>`;

    const setInfo = (item) => {
      infoIcon.innerHTML = item.isDir ? folderSVG(56) : fileSVG(56);
      infoName.textContent = item.name;
      diType.textContent = item.isDir ? "Folder" : "Config / Script";
      diSize.textContent = item.sizeLabel || "—";
    };

    const renderLoc = (loc) => {
      curLoc = loc;
      el.querySelectorAll(".dol-place-btn").forEach(b => b.classList.toggle("active", b.dataset.loc === loc));
      crumb.textContent = loc === "home" ? "› Home" : (loc === "trash" ? "› Trash" : "› Home › omi-os › " + loc.replace(/\//g, " › "));

      let entries = [];
      if (loc === "home") {
        entries = [
          { name: "hypr",       isDir: true,  target: "dotfiles/hypr",       sizeLabel: "9 files" },
          { name: "quickshell", isDir: true,  target: "dotfiles/quickshell", sizeLabel: "10 files" },
          { name: "zsh",        isDir: true,  target: "dotfiles/zsh",        sizeLabel: "1 file" },
          { name: "scripts",    isDir: true,  target: "scripts",             sizeLabel: "6 files" },
          { name: "archiso",    isDir: true,  target: "archiso",             sizeLabel: "ISO profile" },
          { name: "Desktop",    isDir: true,  target: "home",                sizeLabel: "0 items" },
          { name: "Documents",  isDir: true,  target: "home",                sizeLabel: "0 items" },
          { name: "Downloads",  isDir: true,  target: "home",                sizeLabel: "0 items" },
          { name: "README.md",  isDir: false, path: "README.md",             sizeLabel: "5.2 KiB" }
        ];
      } else if (loc === "trash") {
        entries = [];
      } else {
        entries = state.repoFiles
          .filter(f => f.type === "file" && f.path.startsWith(loc + "/"))
          .map(f => ({ name: f.path.split("/").pop(), isDir: false, path: f.path, sizeLabel: (f.size / 1024).toFixed(1) + " KiB" }));
      }

      const dirs = entries.filter(x => x.isDir).length;
      const files = entries.length - dirs;
      countEl.textContent = `${dirs} folders, ${files} files`;

      if (entries.length === 0) {
        grid.innerHTML = `<div style="grid-column:1/-1;color:#7D8699;text-align:center;padding:30px;">Folder is empty</div>`;
        setInfo({ name: loc === "trash" ? "Trash" : loc, isDir: true, sizeLabel: "0 items" });
        return;
      }

      grid.innerHTML = entries.map((it, i) => `
        <div class="dol-tile ${i === 0 ? "selected" : ""}" data-idx="${i}">
          ${it.isDir ? folderSVG(grid.classList.contains("list-mode") ? 20 : iconPx) : fileSVG(grid.classList.contains("list-mode") ? 20 : iconPx)}
          <span class="dol-tile-name">${it.name}</span>
        </div>
      `).join("");
      setInfo(entries[0]);

      grid.querySelectorAll(".dol-tile").forEach(tile => {
        const it = entries[Number(tile.dataset.idx)];
        tile.onclick = () => {
          grid.querySelectorAll(".dol-tile").forEach(x => x.classList.remove("selected"));
          tile.classList.add("selected");
          setInfo(it);
        };
        tile.ondblclick = async () => {
          if (it.isDir) renderLoc(it.target);
          else if (it.path) {
            const txt = await (await fetch("/api/file?path=" + encodeURIComponent(it.path))).text();
            grid.innerHTML = `<div style="grid-column:1/-1;width:100%"><div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;"><strong style="color:var(--coral-bright)">${it.path}</strong><button class="dol-tb-btn active" id="dol-back-file">← Back</button></div><pre style="margin:0;white-space:pre-wrap;font-family:'JetBrains Mono',monospace;font-size:11px;color:#DCE2EE;user-select:text">${txt.replace(/&/g,"&amp;").replace(/</g,"&lt;")}</pre></div>`;
            grid.querySelector("#dol-back-file").onclick = () => renderLoc(curLoc);
          }
        };
      });
    };

    el.querySelectorAll(".dol-place-btn").forEach(b => { b.onclick = () => renderLoc(b.dataset.loc); });
    el.querySelector("[data-dact='back']").onclick = () => renderLoc("home");
    el.querySelector("[data-dact='up']").onclick = () => renderLoc("home");
    el.querySelector("[data-dact='grid']").onclick = e => {
      grid.classList.remove("list-mode");
      e.currentTarget.classList.add("active");
      el.querySelector("[data-dact='list']").classList.remove("active");
      renderLoc(curLoc);
    };
    el.querySelector("[data-dact='list']").onclick = e => {
      grid.classList.add("list-mode");
      e.currentTarget.classList.add("active");
      el.querySelector("[data-dact='grid']").classList.remove("active");
      renderLoc(curLoc);
    };
    el.querySelector("[data-dact='info']").onclick = () => {
      infoPane.style.display = infoPane.style.display === "none" ? "flex" : "none";
    };
    zoom.oninput = e => {
      iconPx = Number(e.target.value);
      e.target.style.setProperty("--pct", Math.round(((iconPx - 32) / 30) * 100) + "%");
      renderLoc(curLoc);
    };

    renderLoc("home");
  }

  if (w.type === "code") {
    const list = el.querySelector(".explorer-list");
    const crumb = el.querySelector(".dolphin-crumb");
    const showDir = async dir => {
      if (crumb) crumb.textContent = "Home › omi-os › " + dir.replace(/\//g, " › ");
      const files = state.repoFiles.filter(f => f.type === "file" && f.path.startsWith(dir + "/"));
      list.innerHTML = files.map(f => {
        const name = f.path.split("/").pop();
        return `<div class="exp-row" data-p="${f.path}"><span>${name}</span><small style="color:var(--text-dim)">${f.size} B</small></div>`;
      }).join("");
      list.querySelectorAll(".exp-row").forEach(r => {
        r.onclick = async () => {
          const text = await (await fetch("/api/file?path=" + encodeURIComponent(r.dataset.p))).text();
          list.innerHTML = `<div style="margin-bottom:8px;display:flex;justify-content:space-between;align-items:center;"><strong style="color:var(--coral-bright)">${r.dataset.p}</strong><button class="toggle-pill" style="height:25px;padding:0 10px" id="exp-back">← Back</button></div><pre style="margin:0;white-space:pre-wrap;font-family:'JetBrains Mono',monospace;font-size:11px;color:#CFD6E4;user-select:text">${text.replace(/&/g,"&amp;").replace(/</g,"&lt;")}</pre>`;
          list.querySelector("#exp-back").onclick = () => showDir(dir);
        };
      });
      if (w.type === "code" && files[0]) {
        list.querySelector(".exp-row")?.click();
      }
    };
    el.querySelectorAll(".exp-nav").forEach(b => {
      b.onclick = () => {
        el.querySelectorAll(".exp-nav").forEach(x => x.classList.remove("active"));
        b.classList.add("active");
        showDir(b.dataset.dir);
      };
    });
    showDir("dotfiles/hypr");
  }
}

function applyLayout() {
  const gap = Number(document.getElementById("st-gap")?.value || 10);
  const bx = gap, by = 34 + gap;
  const bw = window.innerWidth - gap * 2;
  const bh = window.innerHeight - 34 - 78 - gap * 2;

  const vis = state.windows.filter(w => w.ws === state.workspace && !w.minimized);
  const tiled = vis.filter(w => !w.floating && !w.maximized);

  if (tiled.length === 1) {
    tiled[0].x = bx; tiled[0].y = by; tiled[0].w = bw; tiled[0].h = bh;
  } else if (tiled.length >= 2) {
    const hw = Math.floor((bw - gap) / 2);
    tiled[0].x = bx; tiled[0].y = by; tiled[0].w = hw; tiled[0].h = bh;
    const rightCount = tiled.length - 1;
    const eachH = Math.floor((bh - gap * (rightCount - 1)) / rightCount);
    for (let i = 1; i < tiled.length; i++) {
      tiled[i].x = bx + hw + gap;
      tiled[i].y = by + (i - 1) * (eachH + gap);
      tiled[i].w = bw - hw - gap;
      tiled[i].h = eachH;
    }
  }

  state.windows.forEach(w => {
    const el = document.getElementById(w.id);
    if (!el) return;
    const onWs = w.ws === state.workspace;
    el.classList.toggle("hidden-ws", !onWs);
    el.classList.toggle("minimized", w.minimized);
    el.classList.toggle("focused", w.id === state.focusedId && onWs && !w.minimized);

    el.style.left   = (w.maximized ? bx : w.x) + "px";
    el.style.top    = (w.maximized ? by : w.y) + "px";
    el.style.width  = (w.maximized ? bw : w.w) + "px";
    el.style.height = (w.maximized ? bh : w.h) + "px";
  });

  // Update TopBar active title & Dock dots
  const active = state.windows.find(w => w.id === state.focusedId && w.ws === state.workspace && !w.minimized);
  document.getElementById("tb-active-title").textContent = active
    ? (active.type === "kitty" ? "kitty: omi@omios:~" : active.title)
    : "Omi OS";

  document.querySelectorAll(".ws-pill").forEach(p => {
    p.classList.toggle("active", Number(p.dataset.ws) === state.workspace);
  });

  document.querySelectorAll(".dock-btn[data-app]").forEach(btn => {
    const t = btn.dataset.app;
    const matches = state.windows.filter(w => w.type === t);
    btn.classList.toggle("running", matches.length > 0);
    btn.classList.toggle("minimized", matches.length > 0 && matches.every(w => w.minimized));
  });
}

function focusWindow(id) {
  state.focusedId = id;
  const el = document.getElementById(id);
  if (el) el.style.zIndex = String(++state.zSeq);
  applyLayout();
}

function closeWindow(id) {
  const idx = state.windows.findIndex(w => w.id === id);
  if (idx === -1) return;
  state.windows.splice(idx, 1);
  document.getElementById(id)?.remove();
  const next = state.windows.filter(w => w.ws === state.workspace && !w.minimized).pop();
  state.focusedId = next ? next.id : null;
  applyLayout();
}

function toggleAppFromDock(type) {
  const win = state.windows.find(w => w.type === type);
  if (!win) { spawnWindow(type); return; }
  if (win.minimized) {
    win.minimized = false;
    win.ws = state.workspace;
    focusWindow(win.id);
  } else if (state.focusedId === win.id && win.ws === state.workspace) {
    win.minimized = true;
    applyLayout();
  } else {
    state.workspace = win.ws;
    focusWindow(win.id);
  }
}

function beginDrag(e, w) {
  if (e.button !== 0) return;
  focusWindow(w.id);
  w.floating = true;
  w.maximized = false;

  const el = document.getElementById(w.id);
  el.classList.add("dragging");
  const sx = e.clientX, sy = e.clientY, ox = w.x, oy = w.y;
  const ghost = document.getElementById("snap-preview");
  let snap = null;

  const move = ev => {
    w.x = ox + (ev.clientX - sx);
    w.y = Math.max(36, oy + (ev.clientY - sy));
    el.style.left = w.x + "px";
    el.style.top = w.y + "px";

    if (ev.clientX <= 14) {
      snap = { x: 10, y: 44, w: Math.floor(window.innerWidth / 2 - 15), h: window.innerHeight - 126 };
    } else if (ev.clientX >= window.innerWidth - 14) {
      const hw = Math.floor(window.innerWidth / 2 - 15);
      snap = { x: window.innerWidth - hw - 10, y: 44, w: hw, h: window.innerHeight - 126 };
    } else snap = null;

    if (snap) {
      ghost.style.left = snap.x + "px"; ghost.style.top = snap.y + "px";
      ghost.style.width = snap.w + "px"; ghost.style.height = snap.h + "px";
      ghost.classList.add("visible");
    } else ghost.classList.remove("visible");
  };

  const up = () => {
    window.removeEventListener("mousemove", move);
    window.removeEventListener("mouseup", up);
    el.classList.remove("dragging");
    ghost.classList.remove("visible");
    if (snap) { w.x = snap.x; w.y = snap.y; w.w = snap.w; w.h = snap.h; }
    applyLayout();
  };
  window.addEventListener("mousemove", move);
  window.addEventListener("mouseup", up);
}

function beginResize(e, w, dir) {
  e.stopPropagation();
  e.preventDefault();
  focusWindow(w.id);
  w.floating = true;
  w.maximized = false;

  const el = document.getElementById(w.id);
  el.classList.add("resizing");
  const sx = e.clientX, sy = e.clientY, ox = w.x, oy = w.y, ow = w.w, oh = w.h;

  const move = ev => {
    const dx = ev.clientX - sx, dy = ev.clientY - sy;
    if (dir.includes("e")) w.w = Math.max(280, ow + dx);
    if (dir.includes("s")) w.h = Math.max(200, oh + dy);
    if (dir.includes("w")) { const nw = Math.max(280, ow - dx); w.x = ox + (ow - nw); w.w = nw; }
    if (dir.includes("n")) { const nh = Math.max(200, oh - dy); w.y = Math.max(36, oy + (oh - nh)); w.h = nh; }
    el.style.left = w.x + "px"; el.style.top = w.y + "px";
    el.style.width = w.w + "px"; el.style.height = w.h + "px";
  };

  const up = () => {
    window.removeEventListener("mousemove", move);
    window.removeEventListener("mouseup", up);
    el.classList.remove("resizing");
    applyLayout();
  };
  window.addEventListener("mousemove", move);
  window.addEventListener("mouseup", up);
}

// ----------------------------------------------------------------------------
// Top Bar, Dashboard, Ring Gauges, Sparklines & Modals
// ----------------------------------------------------------------------------
function wireTopBar() {
  const toggleDash = () => document.getElementById("dashboard-panel").classList.toggle("hidden");

  document.getElementById("btn-launcher").onclick = openLauncher;
  document.getElementById("btn-clock").onclick = toggleDash;
  document.getElementById("tb-bell").onclick = toggleDash;
  document.getElementById("tb-help").onclick = () => document.getElementById("help-modal").classList.toggle("open");
  const powerMenu = document.getElementById("power-menu");
  document.getElementById("tb-power").onclick = (e) => {
    e.stopPropagation();
    powerMenu.style.display = powerMenu.style.display === "flex" ? "none" : "flex";
  };
  document.addEventListener("click", (e) => {
    if (powerMenu && powerMenu.style.display === "flex" && !powerMenu.contains(e.target)) {
      powerMenu.style.display = "none";
    }
  });
  window.runPowerAction = function(action) {
    if (powerMenu) powerMenu.style.display = "none";
    const msgs = {
      displays: "Opening Monitor Settings (nwg-displays) — resolution, refresh rate & multi-monitor layout.",
      lock:     "Locking screen (hyprlock)…",
      sleep:    "Entering Sleep mode (systemctl suspend)…",
      signout:  "Signing out of Hyprland session…",
      restart:  "Restarting PC (systemctl reboot)…",
      poweroff: "Powering off PC (systemctl poweroff)…"
    };
    if (typeof showToast === "function") showToast(msgs[action] || "Done");
  };

  document.querySelectorAll(".ws-pill").forEach(b => {
    b.onclick = () => { state.workspace = Number(b.dataset.ws); applyLayout(); };
  });
  document.getElementById("ws-bar").addEventListener("wheel", e => {
    state.workspace = Math.max(1, Math.min(4, state.workspace + (e.deltaY > 0 ? 1 : -1)));
    applyLayout();
  });

  const syncVol = v => {
    state.volume = Number(v);
    ["tb-vol", "dash-vol"].forEach(id => {
      const s = document.getElementById(id);
      s.value = state.volume;
      s.style.setProperty("--pct", state.volume + "%");
    });
  };
  document.getElementById("tb-vol").oninput = e => syncVol(e.target.value);
  document.getElementById("dash-vol").oninput = e => syncVol(e.target.value);
}

function wireDashboard() {
  const dashEl = document.getElementById("dashboard-panel");
  const minBtn = document.getElementById("dash-min-btn");

  minBtn.onclick = () => {
    const isCollapsed = dashEl.classList.toggle("collapsed");
    minBtn.textContent = isCollapsed ? "⌄" : "—";
    minBtn.title = isCollapsed ? "Expand Dashboard" : "Minimize / Collapse Dashboard";
  };

  document.getElementById("dash-close-btn").onclick = () => {
    dashEl.classList.add("hidden");
  };

  // Tab switching
  document.querySelectorAll(".dash-tab").forEach(btn => {
    btn.onclick = () => {
      dashEl.classList.remove("collapsed");
      minBtn.textContent = "—";
      document.querySelectorAll(".dash-tab").forEach(x => x.classList.remove("active"));
      btn.classList.add("active");
      const t = btn.dataset.tab;
      document.getElementById("tab-main").style.display   = t === "main"   ? "block" : "none";
      document.getElementById("tab-safety").style.display = t === "safety" ? "block" : "none";
      document.getElementById("tab-perf").style.display   = t === "perf"   ? "block" : "none";
    };
  });

  const toggleWifi = () => {
    state.wifi = !state.wifi;
    document.getElementById("pill-wifi").classList.toggle("active", state.wifi);
    document.getElementById("tb-wifi").classList.toggle("muted-off", !state.wifi);
  };
  const toggleBt = () => {
    state.bt = !state.bt;
    document.getElementById("pill-bt").classList.toggle("active", state.bt);
    document.getElementById("tb-bt").classList.toggle("muted-off", !state.bt);
  };
  document.getElementById("pill-wifi").onclick = toggleWifi;
  document.getElementById("tb-wifi").onclick = toggleWifi;
  document.getElementById("pill-bt").onclick = toggleBt;
  document.getElementById("tb-bt").onclick = toggleBt;

  document.getElementById("pill-night").onclick = () => {
    state.nightLight = !state.nightLight;
    document.getElementById("pill-night").classList.toggle("active", state.nightLight);
    document.body.classList.toggle("night-light", state.nightLight);
  };

  document.getElementById("pill-float").onclick = toggleFloatingMode;

  document.getElementById("dash-bright").oninput = e => {
    const val = Number(e.target.value);
    e.target.style.setProperty("--pct", Math.round(((val - 45) / 65) * 100) + "%");
    document.getElementById("desktop").style.filter = `brightness(${val / 95})`;
  };

  // Now Playing buttons
  document.getElementById("np-next").onclick = () => {
    state.trackIdx = (state.trackIdx + 1) % TRACKS.length;
    document.getElementById("np-track").textContent = TRACKS[state.trackIdx];
  };

  // Performance / Hyprland Studio Sliders
  document.getElementById("st-round").oninput = e => {
    const v = Number(e.target.value);
    e.target.style.setProperty("--pct", Math.round((v / 22) * 100) + "%");
    document.getElementById("st-round-lbl").textContent = v + " px";
    document.documentElement.style.setProperty("--radius-win", v + "px");
  };
  document.getElementById("st-blur").oninput = e => {
    const v = Number(e.target.value);
    e.target.style.setProperty("--pct", Math.round((v / 32) * 100) + "%");
    document.getElementById("st-blur-lbl").textContent = v + " px";
    document.documentElement.style.setProperty("--blur-amt", v + "px");
  };
  document.getElementById("st-gap").oninput = e => {
    const v = Number(e.target.value);
    e.target.style.setProperty("--pct", Math.round(((v - 4) / 20) * 100) + "%");
    document.getElementById("st-gap-lbl").textContent = v + " px";
    applyLayout();
  };
}

function toggleFloatingMode() {
  state.floatingMode = !state.floatingMode;
  document.getElementById("pill-float").classList.toggle("active", state.floatingMode);
  document.getElementById("pill-float-lbl").textContent = state.floatingMode ? "Floating Mode" : "Auto-Tile";
  document.getElementById("ctx-float-lbl").textContent = state.floatingMode ? "Switch to Auto-Tile Mode" : "Switch to Floating Mode";
  state.windows.filter(w => w.ws === state.workspace).forEach((w, i) => {
    w.floating = state.floatingMode;
    w.maximized = false;
    if (w.floating) {
      w.w = 430; w.h = 344;
      w.x = 24 + i * 44; w.y = Math.max(80, window.innerHeight - 430 - i * 32);
    }
  });
  applyLayout();
}

function selectTrack(idx) {
  state.trackIdx = idx;
  document.getElementById("np-track").textContent = TRACKS[idx];
}

function setWallpaperChoice(file) {
  document.getElementById("desktop").style.backgroundImage = `url('/wallpapers/${file}')`;
}

function enableDockReordering() {
  const dock = document.getElementById("dock");
  const getKey = el => el.dataset.app || el.dataset.dock || "";

  // Restore saved icon order from localStorage if present
  try {
    const saved = JSON.parse(localStorage.getItem("omi-dock-order") || "[]");
    if (Array.isArray(saved) && saved.length) {
      const div = dock.querySelector(".dock-divider");
      saved.forEach(k => {
        const btn = [...dock.querySelectorAll(".dock-btn")].find(b => getKey(b) === k);
        if (btn) dock.insertBefore(btn, div && k !== "uninstall" ? div : null);
      });
    }
  } catch (_) {}

  let suppressNextClick = false;
  dock.addEventListener("click", e => {
    if (suppressNextClick) {
      e.stopImmediatePropagation();
      e.preventDefault();
      suppressNextClick = false;
    }
  }, true);

  dock.querySelectorAll(".dock-btn").forEach(btn => {
    btn.addEventListener("mousedown", e => {
      if (e.button !== 0) return;
      const startX = e.clientX;
      let dragging = false;
      let targetBtn = null;

      const onMove = ev => {
        if (!dragging && Math.abs(ev.clientX - startX) > 6) {
          dragging = true;
          btn.classList.add("dock-dragging");
        }
        if (!dragging) return;
        dock.querySelectorAll(".dock-btn").forEach(b => b.classList.remove("dock-drop-target"));
        const over = [...dock.querySelectorAll(".dock-btn")].find(b => {
          if (b === btn) return false;
          const r = b.getBoundingClientRect();
          return ev.clientX >= r.left && ev.clientX <= r.right;
        });
        targetBtn = over || null;
        if (targetBtn) {
          targetBtn.classList.add("dock-drop-target");
          const r = targetBtn.getBoundingClientRect();
          if (ev.clientX < r.left + r.width / 2) dock.insertBefore(btn, targetBtn);
          else dock.insertBefore(btn, targetBtn.nextSibling);
        }
      };

      const onUp = () => {
        window.removeEventListener("mousemove", onMove);
        window.removeEventListener("mouseup", onUp);
        btn.classList.remove("dock-dragging");
        dock.querySelectorAll(".dock-btn").forEach(b => b.classList.remove("dock-drop-target"));
        if (dragging) {
          suppressNextClick = true;
          setTimeout(() => { suppressNextClick = false; }, 0);
          const order = [...dock.querySelectorAll(".dock-btn")].map(getKey);
          try { localStorage.setItem("omi-dock-order", JSON.stringify(order)); } catch (_) {}
        }
      };

      window.addEventListener("mousemove", onMove);
      window.addEventListener("mouseup", onUp);
    });
  });
}

function wireDockAndMenus() {
  document.querySelectorAll(".dock-btn[data-app]").forEach(btn => {
    btn.onclick = () => {
      document.getElementById("dashboard-panel").classList.add("hidden");
      toggleAppFromDock(btn.dataset.app);
    };
  });
  document.querySelector("[data-dock='launcher']").onclick = openLauncher;
  document.querySelector("[data-dock='uninstall']").onclick = openUninstaller;
  document.querySelector("[data-dock='dashboard']").onclick = () => {
    document.getElementById("dashboard-panel").classList.toggle("hidden");
  };

  const desk = document.getElementById("desktop");
  const ctx = document.getElementById("ctx-menu");
  desk.onclick = () => {
    ctx.classList.remove("open");
    document.getElementById("dashboard-panel").classList.add("hidden");
  };
  desk.oncontextmenu = e => {
    e.preventDefault();
    ctx.style.left = Math.min(window.innerWidth - 240, e.clientX) + "px";
    ctx.style.top = Math.min(window.innerHeight - 230, Math.max(40, e.clientY)) + "px";
    ctx.classList.add("open");
  };

  ctx.querySelectorAll("[data-ctx]").forEach(b => {
    b.onclick = () => {
      ctx.classList.remove("open");
      const a = b.dataset.ctx;
      if (a === "dashboard") document.getElementById("dashboard-panel").classList.remove("hidden");
      if (a === "float") toggleFloatingMode();
      if (a === "kitty" || a === "code") spawnWindow(a);
      if (a === "thunar") spawnWindow("dolphin");
      if (a === "help") document.getElementById("help-modal").classList.add("open");
    };
  });

  document.querySelectorAll(".modal-layer").forEach(m => {
    m.onclick = closeModals;
  });

  window.addEventListener("keydown", e => {
    if (e.key === "Escape") closeModals();
    if (e.altKey && e.code === "Space") { e.preventDefault(); openLauncher(); }
    if (e.altKey && e.key === "/") { e.preventDefault(); document.getElementById("help-modal").classList.toggle("open"); }
  });

  window.addEventListener("resize", applyLayout);
}

const STORE_CATALOG = [
  { id: "steam",       name: "Steam + Proton",     pkg: "steam",                 cat: "Gaming",   src: "Arch",    size: "412 MiB", desc: "Play PC & Windows games via Proton" },
  { id: "heroic",      name: "Heroic Games",       pkg: "heroic-games-launcher", cat: "Gaming",   src: "AUR",     size: "185 MiB", desc: "Epic Games, GOG & Amazon launcher" },
  { id: "discord",     name: "Discord",            pkg: "discord",               cat: "Social",   src: "Arch",    size: "194 MiB", desc: "Voice, video & community chat" },
  { id: "telegram",    name: "Telegram Desktop",   pkg: "telegram-desktop",      cat: "Social",   src: "Arch",    size: "92 MiB",  desc: "Fast cloud messaging client" },
  { id: "spotify",     name: "Spotify",            pkg: "spotify",               cat: "Creative", src: "Flatpak", size: "210 MiB", desc: "Music streaming with MPRIS controls" },
  { id: "obs",         name: "OBS Studio",         pkg: "obs-studio",            cat: "Creative", src: "Arch",    size: "162 MiB", desc: "Wayland screen recording & streaming" },
  { id: "blender",     name: "Blender",            pkg: "blender",               cat: "Creative", src: "Arch",    size: "490 MiB", desc: "3D modeling, animation & rendering" },
  { id: "code",        name: "VS Code (OSS)",      pkg: "code",                  cat: "Dev",      src: "Arch",    size: "310 MiB", desc: "Modern code & dotfiles editor" },
  { id: "firefox",     name: "Mozilla Firefox",    pkg: "firefox",               cat: "Social",   src: "Arch",    size: "248 MiB", desc: "Privacy-first Wayland browser" },
  { id: "libreoffice", name: "LibreOffice",        pkg: "libreoffice-fresh",     cat: "Dev",      src: "Arch",    size: "520 MiB", desc: "Docs, spreadsheets & slides" }
];

let installedApps = [
  { id: "firefox",     name: "Mozilla Firefox",  pkg: "firefox",           size: "248 MiB" },
  { id: "discord",     name: "Discord",          pkg: "discord",           size: "194 MiB" },
  { id: "steam",       name: "Steam + Proton",   pkg: "steam",             size: "412 MiB" },
  { id: "code",        name: "VS Code (OSS)",    pkg: "code",              size: "310 MiB" },
  { id: "libreoffice", name: "LibreOffice",      pkg: "libreoffice-fresh", size: "520 MiB" },
  { id: "galculator",  name: "Galculator",       pkg: "galculator",        size: "4.2 MiB" },
  { id: "obs",         name: "OBS Studio",       pkg: "obs-studio",        size: "162 MiB" }
];
let confirmUninstallId = "";

function openUninstaller() {
  closeModals();
  confirmUninstallId = "";
  const modal = document.getElementById("uninstall-modal");
  const inp = document.getElementById("uninstall-search");
  modal.classList.add("open");
  inp.value = "";
  renderUninstaller("");
  setTimeout(() => inp.focus(), 40);
  inp.oninput = () => renderUninstaller(inp.value);
}

function renderUninstaller(q) {
  const host = document.getElementById("uninstall-list");
  const ql = q.trim().toLowerCase();
  const list = installedApps.filter(a => !ql || a.name.toLowerCase().includes(ql) || a.pkg.includes(ql));
  if (list.length === 0) {
    host.innerHTML = `<div style="padding:18px;text-align:center;color:var(--text-dim)">No matching installed apps</div>`;
    return;
  }
  host.innerHTML = list.map(a => {
    const c = confirmUninstallId === a.id;
    return `
      <div class="br-card" style="padding:8px 11px;display:flex;align-items:center;justify-content:space-between;border-color:${c ? '#E05C5C' : 'var(--hairline)'}">
        <div><strong>${a.name}</strong><div style="font-size:10.5px;color:var(--text-sub)">${a.pkg} · ${a.size}</div></div>
        <button class="toggle-pill" style="height:26px;padding:0 11px;${c ? 'background:#E05C5C;border-color:#FF7B7B;color:#fff' : ''}" data-uid="${a.id}">${c ? 'Confirm Delete' : 'Uninstall'}</button>
      </div>`;
  }).join("");

  host.querySelectorAll("[data-uid]").forEach(btn => {
    btn.onclick = () => {
      const id = btn.dataset.uid;
      if (confirmUninstallId !== id) {
        confirmUninstallId = id;
        renderUninstaller(document.getElementById("uninstall-search").value);
      } else {
        const app = installedApps.find(x => x.id === id);
        installedApps = installedApps.filter(x => x.id !== id);
        confirmUninstallId = "";
        renderUninstaller(document.getElementById("uninstall-search").value);
        if (app) showToast(`Uninstalled <strong>${app.name}</strong> (<code>pacman -Rns ${app.pkg}</code>).`);
      }
    };
  });
}

function openLauncher() {
  const modal = document.getElementById("launcher-modal");
  const inp = document.getElementById("launcher-input");
  modal.classList.add("open");
  inp.value = "";
  renderLauncher("");
  setTimeout(() => inp.focus(), 40);
  inp.oninput = () => renderLauncher(inp.value);
}

function renderLauncher(q) {
  const host = document.getElementById("launcher-results");
  const ql = q.trim().toLowerCase();
  const list = APPS.filter(a => !ql || a.name.toLowerCase().includes(ql) || a.sub.toLowerCase().includes(ql) || (a.kw || "").includes(ql)).slice(0, 8);
  host.innerHTML = list.map(a => `
    <div class="launcher-item" data-id="${a.id}">
      <div><strong>${a.name}</strong><div style="font-size:11px;color:var(--text-sub)">${a.sub}</div></div>
      <span style="color:var(--coral-bright);font-size:10.5px">${a.badge || "App"} ↵</span>
    </div>
  `).join("");
  host.querySelectorAll(".launcher-item").forEach(el => {
    el.onclick = () => {
      const id = el.dataset.id;
      closeModals();
      if (id === "dash") document.getElementById("dashboard-panel").classList.remove("hidden");
      else if (id === "act-welcome") openWelcomeWizard();
      else if (id.startsWith("act-")) runSafetyAction(id.slice(4));
      else spawnWindow(id);
    };
  });
}

let toastTimer = null;
function showToast(msg) {
  const t = document.getElementById("omi-toast");
  t.innerHTML = `<strong style="color:var(--coral-bright)">Omi OS</strong> · ${msg}`;
  t.style.display = "block";
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { t.style.display = "none"; }, 3800);
}

function runSafetyAction(act) {
  document.getElementById("dashboard-panel").classList.add("hidden");
  if (act === "update") showToast("Running <code>omi-update</code>: Arch News RSS clean ✓ · Btrfs snapshot ready · yay -Syu");
  else if (act === "snapshot") showToast("Created bootable Btrfs snapshot in GRUB (<code>snapper -c root create</code>).");
  else if (act === "reset") {
    document.documentElement.style.setProperty("--radius-win", "13px");
    document.documentElement.style.setProperty("--blur-amt", "22px");
    showToast("Backed up to <code>~/.config/omi-backup</code> and restored pristine Omi OS UI.");
  }
  else if (act === "displays") showToast("Launched <code>nwg-displays</code> visual multi-monitor layout editor.");
  else if (act === "screenshot") showToast("Region captured → opened in <code>satty</code> annotation editor & copied to clipboard.");
  else if (act === "record") showToast("Toggled <code>wf-recorder</code> screen capture → <code>~/Videos/</code>.");
  else if (act === "bt") { document.getElementById("pill-bt").click(); showToast("Toggled Bluetooth adapter."); }
}

let wizIdx = 0;
function openWelcomeWizard() {
  closeModals();
  wizIdx = 0;
  document.getElementById("welcome-modal").classList.add("open");
  renderWizardStep();
}

function wizStep(delta) {
  wizIdx += delta;
  if (wizIdx < 0) wizIdx = 0;
  if (wizIdx > 2) {
    closeModals();
    showToast("Onboarding complete! Saved <code>~/.config/omi-os/.welcomed</code>.");
    return;
  }
  renderWizardStep();
}

function renderWizardStep() {
  const titles = [
    "Step 1 of 3 — Style & Window Mode",
    "Step 2 of 3 — Quick Starter App Bundles",
    "Step 3 of 3 — 30-Second Interactive Tour"
  ];
  document.getElementById("wiz-title").textContent = titles[wizIdx];
  document.getElementById("wiz-back").style.visibility = wizIdx === 0 ? "hidden" : "visible";
  document.getElementById("wiz-next").textContent = wizIdx === 2 ? "Finish & Launch ✓" : "Continue →";

  const body = document.getElementById("wiz-body");
  if (wizIdx === 0) {
    body.innerHTML = `
      <div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;margin-bottom:12px;">
        <div class="br-card" style="padding:12px;cursor:pointer;border-color:${state.floatingMode ? 'var(--coral)' : 'var(--hairline)'}" onclick="if(!state.floatingMode)toggleFloatingMode();renderWizardStep()">
          <strong style="color:var(--coral-bright)">Hybrid Floating (Default)</strong>
          <div style="font-size:11px;color:var(--text-sub);margin-top:4px;">Windows/macOS ergonomics: drag borders, edge snap & minimize to Dock.</div>
        </div>
        <div class="br-card" style="padding:12px;cursor:pointer;border-color:${!state.floatingMode ? 'var(--coral)' : 'var(--hairline)'}" onclick="if(state.floatingMode)toggleFloatingMode();renderWizardStep()">
          <strong>Hyprland Auto-Tiling</strong>
          <div style="font-size:11px;color:var(--text-sub);margin-top:4px;">Automatic zero-overlap grid tiling as you open apps.</div>
        </div>
      </div>`;
  } else if (wizIdx === 1) {
    body.innerHTML = `
      <div style="display:flex;flex-direction:column;gap:7px;font-size:12px;">
        <label class="br-card" style="padding:8px 11px;display:flex;gap:8px;cursor:pointer"><input type="checkbox" checked /> <span><strong>Firefox / Zen Browser</strong> — Wayland web browser</span></label>
        <label class="br-card" style="padding:8px 11px;display:flex;gap:8px;cursor:pointer"><input type="checkbox" /> <span><strong>Discord</strong> — Voice & chat</span></label>
        <label class="br-card" style="padding:8px 11px;display:flex;gap:8px;cursor:pointer"><input type="checkbox" /> <span><strong>Steam + Proton</strong> — Linux & Windows gaming</span></label>
        <label class="br-card" style="padding:8px 11px;display:flex;gap:8px;cursor:pointer"><input type="checkbox" /> <span><strong>VS Code &amp; LibreOffice</strong> — Dev &amp; productivity</span></label>
      </div>`;
  } else {
    body.innerHTML = `
      <div style="display:flex;flex-direction:column;gap:8px;font-size:12px;">
        <div class="br-card" style="padding:10px 12px;"><strong style="color:var(--coral-bright)">1. Top Bar &amp; Workspaces [1..4]</strong> — Click pills or swipe to switch; click Clock for Dashboard.</div>
        <div class="br-card" style="padding:10px 12px;"><strong style="color:var(--coral-bright)">2. [?] Cheat Sheet (Super + ?)</strong> — Always one click away so you never get stuck.</div>
        <div class="br-card" style="padding:10px 12px;"><strong style="color:var(--coral-bright)">3. System &amp; Safety Hub</strong> — Bootable Btrfs rollbacks, Safe Updates &amp; 1-Click UI Reset.</div>
      </div>`;
  }
}

function closeModals() {
  document.querySelectorAll(".modal-layer").forEach(m => m.classList.remove("open"));
  document.getElementById("ctx-menu").classList.remove("open");
  document.getElementById("dashboard-panel").classList.add("hidden");
}

function updateClock() {
  const now = new Date();
  const wk = now.toLocaleDateString("en-US", { weekday: "short" });
  const mo = now.toLocaleDateString("en-US", { month: "short" });
  const dy = now.getDate();
  const tm = now.toLocaleTimeString("en-US", { hour: "numeric", minute: "2-digit", hour12: true });
  document.getElementById("btn-clock").textContent = `${wk} ${mo} ${dy}, ${tm}`;
}

function tickTelemetry() {
  const gpuT = 37 + Math.floor(Math.random() * 4);
  const cpuT = 52 + Math.floor(Math.random() * 6);
  const gpuU = 10 + Math.floor(Math.random() * 6);
  const cpuU = 24 + Math.floor(Math.random() * 9);

  document.getElementById("val-gpu").textContent = gpuT + "°C";
  document.getElementById("foot-gpu").textContent = gpuU + "% Usage";
  document.getElementById("val-cpu").textContent = cpuT + "°C";
  document.getElementById("foot-cpu").textContent = cpuU + "% Usage";

  // Shift live sparklines smoothly
  state.spark1.shift();
  state.spark1.push(14 + Math.floor(Math.random() * 17));
  state.spark2.shift();
  state.spark2.push(57 + Math.floor(Math.random() * 6));

  const pts1 = state.spark1.map((y, i) => `${Math.round((i / 11) * 130)},${y}`);
  const pts2 = state.spark2.map((y, i) => `${Math.round((i / 11) * 130)},${y}`);
  document.getElementById("spark-line-1").setAttribute("d", "M" + pts1.join(" L"));
  document.getElementById("spark-area-1").setAttribute("d", "M" + pts1.join(" L") + " L130,40 L0,40 Z");
  document.getElementById("spark-line-2").setAttribute("d", "M" + pts2.join(" L"));
}

function renderMiniCalendar() {
  const now = new Date();
  const first = new Date(now.getFullYear(), now.getMonth(), 1).getDay();
  const total = new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate();
  const headers = ["S","M","T","W","T","F","S"].map(d => `<div class="mini-cal-dow">${d}</div>`).join("");
  let html = headers;
  for (let i = 0; i < first; i++) html += `<div></div>`;
  for (let d = 1; d <= total; d++) {
    html += `<div class="${d === now.getDate() ? "mini-cal-today" : ""}">${d}</div>`;
  }
  document.getElementById("mini-cal-grid").innerHTML = html;
}

window.addEventListener("DOMContentLoaded", init);
