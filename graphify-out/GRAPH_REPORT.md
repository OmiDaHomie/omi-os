# Graph Report - omi-os  (2026-12-10)

## Corpus Check
- Corpus is ~14,769 words - fits in a single context window. You may not need a graph.

## Summary
- 95 nodes · 131 edges · 21 communities (7 shown, 14 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 4 edges (avg confidence: 0.76)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Live Interactive Preview
- Live Interactive Preview
- Live Interactive Preview
- Live Interactive Preview
- ArchISO & Installer Pipeline
- Live Interactive Preview
- ArchISO & Installer Pipeline
- ArchISO & Installer Pipeline
- ArchISO & Installer Pipeline
- Module Group 10
- Hyprland Config & Scripts
- Hyprland Config & Scripts
- Hyprland Config & Scripts
- Hyprland Config & Scripts
- Hyprland Config & Scripts
- Module Group 16
- Module Group 20

## God Nodes (most connected - your core abstractions)
1. `applyLayout()` - 12 edges
2. `mountWindow()` - 9 edges
3. `wireDockAndMenus()` - 9 edges
4. `shell.qml (Quickshell Root)` - 9 edges
5. `init()` - 8 edges
6. `spawnWindow()` - 8 edges
7. `focusWindow()` - 8 edges
8. `ShellState.qml (IPC & Telemetry)` - 7 edges
9. `hyprland.conf (Main Entry)` - 7 edges
10. `toggleAppFromDock()` - 5 edges

## Surprising Connections (you probably didn't know these)
- `preview/index.html (Live Simulator UI)` --simulates--> `shell.qml (Quickshell Root)`  [INFERRED]
  preview/index.html → dotfiles/quickshell/shell.qml
- `README.md (Omi OS Architecture)` --documents--> `shell.qml (Quickshell Root)`  [EXTRACTED]
  README.md → dotfiles/quickshell/shell.qml
- `README.md (Omi OS Architecture)` --documents--> `hyprland.conf (Main Entry)`  [EXTRACTED]
  README.md → dotfiles/hypr/hyprland.conf
- `shell.qml (Quickshell Root)` --instantiates--> `Launcher.qml (Action Spotlight)`  [EXTRACTED]
  dotfiles/quickshell/shell.qml → dotfiles/quickshell/Launcher.qml
- `shell.qml (Quickshell Root)` --instantiates--> `Widgets.qml (Sparklines & Shortcuts)`  [EXTRACTED]
  dotfiles/quickshell/shell.qml → dotfiles/quickshell/Widgets.qml

## Import Cycles
- None detected.

## Communities (21 total, 14 thin omitted)

### Community 0 - "Live Interactive Preview"
Cohesion: 0.17
Nodes (15): README.md (Omi OS Architecture), gpu.conf (Auto-Detected GPU Env), input.conf (follow_mouse=2 & Gestures), look.conf (Blur & Borders), rules.conf (Float & Layer Blur), keybinds.conf (Shortcuts & Drag), hyprland.conf (Main Entry), preview/index.html (Live Simulator UI) (+7 more)

### Community 1 - "Live Interactive Preview"
Cohesion: 0.18
Nodes (12): APPS, ARCH_ASCII, attachAppLogic(), init(), renderMiniCalendar(), renderWindowBody(), state, tickTelemetry() (+4 more)

### Community 2 - "Live Interactive Preview"
Cohesion: 0.18
Nodes (8): fs, http, listRepoFiles(), MIME, path, PORT, REPO_ROOT, server

### Community 3 - "Live Interactive Preview"
Cohesion: 0.61
Nodes (8): applyLayout(), beginDrag(), beginResize(), closeWindow(), focusWindow(), mountWindow(), spawnWindow(), toggleAppFromDock()

### Community 4 - "ArchISO & Installer Pipeline"
Cohesion: 0.48
Nodes (6): info(), ok(), PATH, run_cmd(), install-local.sh script, warn()

### Community 5 - "Live Interactive Preview"
Cohesion: 0.50
Nodes (5): closeModals(), openLauncher(), renderLauncher(), toggleFloatingMode(), wireDockAndMenus()

### Community 6 - "ArchISO & Installer Pipeline"
Cohesion: 0.83
Nodes (3): err(), info(), build-iso.sh script

## Knowledge Gaps
- **8 isolated node(s):** `PATH`, `Theme.qml (Design Tokens)`, `look.conf (Blur & Borders)`, `input.conf (follow_mouse=2 & Gestures)`, `rules.conf (Float & Layer Blur)` (+3 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 46 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **14 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Are the 2 inferred relationships involving `init()` (e.g. with `app.js` and `tickTelemetry()`) actually correct?**
  _`init()` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PATH`, `Theme.qml (Design Tokens)`, `look.conf (Blur & Borders)` to the rest of the system?**
  _8 weakly-connected nodes found - possible documentation gaps or missing edges._