# PS-AMS for Ubuntu 20.04 (amd64)

Download the artifact from a successful **PS-AMS Ubuntu 20.04** run and extract it. In that folder run:

```sh
sudo apt install ./ps-ams_*focal1_amd64.deb
ps-ams
```

Use the installed launcher or the desktop menu. The launcher sets G_SLICE for this process only. Back up any existing academy database before changing versions. This edition shares the Tauri identifier and data directory with the other Linux build.

The workflow uses a disposable Ubuntu 20.04 container and the regular static export. It adapts Tauri's Linux bridge to postMessage, uses WebKitGTK 4.0 and libsoup 2.4, and checks dynamic linking, package installation, two graphical launches and SQLite integrity. Changes to Tauri, Wry or the HTTP bindings require a fresh compatibility review. Custom scheme POST bodies are unavailable on this WebKit version.
