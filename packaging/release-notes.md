**holotext @VERSION@**: a Markdown viewer with Mermaid diagrams, math and live reload.

### Linux (Flatpak)

```sh
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user ./holotext-@VERSION@-linux-x86_64.flatpak
flatpak run io.github.esteban_plaza.holotext README.md
```

The KDE 6.10 runtime and the QtWebEngine base app come from Flathub automatically.
To make holotext the default Markdown viewer: `xdg-mime default io.github.esteban_plaza.holotext.desktop text/markdown`.

### macOS (Apple Silicon)

Open `holotext-@VERSION@-macos-arm64.dmg` and drag **holotext** to Applications.
If the build isn't notarized, macOS blocks the first launch: right-click the app → **Open**, or run
`xattr -dr com.apple.quarantine /Applications/holotext.app`.

`SHA256SUMS.txt` lists the checksum of every file. Full changes: https://github.com/@REPO@/commits/@VERSION@
