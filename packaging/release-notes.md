**Holotext @VERSION@**: a Markdown and PDF viewer with Mermaid diagrams, math and live reload.

### Linux (Flatpak)

```sh
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user ./holotext-@VERSION@-linux-x86_64.flatpak
flatpak run io.github.esteban_plaza.holotext README.md
```

The KDE 6.10 runtime and the QtWebEngine base app come from Flathub automatically.
To make Holotext the default Markdown viewer: `xdg-mime default io.github.esteban_plaza.holotext.desktop text/markdown`.

### Windows (x64)

Run `holotext-@VERSION@-windows-x64-setup.exe`. It installs for your user (or for everyone, if you choose so),
adds Holotext to the Start menu and to **Open with** for Markdown files. On Windows 11 the window uses Mica.
The installer isn't code-signed yet, so SmartScreen may warn: choose **More info → Run anyway**.

### macOS (Apple Silicon)

Open `holotext-@VERSION@-macos-arm64.dmg` and drag **holotext** to Applications.
If the build isn't notarized, macOS blocks the first launch: right-click the app → **Open**, or run
`xattr -dr com.apple.quarantine /Applications/Holotext.app`.

`SHA256SUMS.txt` lists the checksum of every file. Full changes: https://github.com/@REPO@/commits/@VERSION@
