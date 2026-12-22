# Ribbonize

![LibreOffice Writer with Ribbonize](docs/screenshot.png)

Ribbonize makes LibreOffice on Linux look like Microsoft 365. It switches LibreOffice to the tabbed interface and adds a GTK 3 theme with a light gray ribbon, flat buttons and the active tab underlined in blue. It follows the system's light or dark mode.

It runs on GNOME, KDE, XFCE and other desktops. You only need LibreOffice's GTK 3 plugin (`libreoffice-gtk3`); Qt is not used.

## Install

1. Download `Ribbonize.oxt` from the [latest release](https://github.com/lukasborges/ribbonize/releases/latest), or build it with `python3 build_oxt.py` (output in `dist/Ribbonize.oxt`).
2. In LibreOffice, open **Tools → Extension Manager → Add** and pick the file.
3. Restart LibreOffice and answer **Yes** when it asks to use the Ribbon look. LibreOffice restarts again with the new look.

LibreOffice picks its GTK theme before it loads any extension, so the theme has to be set by whatever starts LibreOffice. Turning the look on creates these files for the current user, without sudo:

| Path | Purpose |
|---|---|
| `~/.local/share/themes/Ribbonize` | The GTK theme |
| `~/.local/share/ribbonize/` | Start-up script that selects the light or dark theme |
| `~/.local/share/applications/libreoffice-*.desktop` | Launchers for the menu and for opening files |
| `~/.local/bin/libreoffice`, `soffice`, `lowriter`, ... | Commands for the terminal |

`~/.local/bin` comes before `/usr/bin` in the default PATH on Fedora, Debian and Ubuntu. On some systems it is only added at the next login. Launchers or commands with these names that you had already changed are left alone, and the confirmation message lists them.

## Turning it on or off

Use the **Ribbon look** button on the **Extension** tab (or **Tools → Add-Ons** in the classic menu interface). It offers to restart LibreOffice. Turning the look off deletes only the files listed above.

To uninstall, turn the look off, then remove the extension in the Extension Manager.

## Dark mode

LibreOffice reads the system color scheme (the `org.freedesktop.appearance` portal, or `gsettings`) when it starts. After changing it, close and reopen LibreOffice.

Keep the icon theme on Automatic in Tools → Options so LibreOffice uses light icons in dark mode. A fixed theme such as Colibre keeps dark icons, which are hard to see.

## Translations

The texts are in `i18n/strings.json`, one block per language. There are 18: English, Brazilian and European Portuguese, Spanish, French, German, Italian, Dutch, Polish, Russian, Ukrainian, Czech, Turkish, Swedish, Japanese, Korean, and Simplified and Traditional Chinese. Only Brazilian Portuguese has been checked by a native speaker.

The extension uses the exact interface language (`pt-BR`), then the language alone (`pt`), then English. To add a language, copy the `en-US` block, change the key to the language code (`ca`, `el`, `hu`...) and translate the seven texts. `build_oxt.py` stops if a text is missing.

## Applying it to every user

An administrator can turn the look on for every user of a computer, however LibreOffice is started:

```bash
sudo ./system-hook.sh install
```

This copies the theme to `/usr/share/themes/Ribbonize` and writes the variables to LibreOffice's `program/ooenv`, which the `soffice` script reads at start-up. No package owns that file, so LibreOffice updates keep it. To undo:

```bash
sudo ./system-hook.sh remove
```

## Microsoft fonts

Their license does not allow redistribution, so the extension does not include them. `microsoft-fonts.sh` downloads the original installers from the corefonts and mscorefonts2 projects on SourceForge, checks each SHA-256 and installs the fonts into `~/.local/share/fonts/msttcore`, without sudo. It needs `cabextract`.

```bash
./microsoft-fonts.sh
```

Without these fonts LibreOffice uses Carlito and Caladea, which have the same metrics as Calibri and Cambria.

## Known limits

- Inactive tab labels use the same color as all other interface text, so the blue tab strip with white labels from the Microsoft 365 Colorful theme can't be reproduced.
- In the sidebar, LibreOffice paints the gray square behind each section's options button itself. The theme can't change it.
- LibreOffice runs through XWayland (`GDK_BACKEND=x11`). On native Wayland it redraws the active tab under the mouse as an inactive one, so the tab disappears or gets a double border.
- All LibreOffice programs share one process, and the first one started sets the look for the rest. If something starts LibreOffice by its full path, bypassing the launchers, the programs opened after it have no theme either.
- Flatpak and Snap builds don't use the system launchers and aren't supported.

## Repository layout

| Path | Contents |
|---|---|
| `theme/Ribbonize/gtk-3.0/` | GTK 3 theme: rules in `ribbonize.css`, colors in `gtk.css` (light) and `gtk-dark.css` (dark), both based on GTK's built-in Adwaita |
| `i18n/strings.json` | Texts in each language |
| `extension/description.xml`, `extension/registry/` | Extension metadata, LibreOffice defaults, the button and the start-up event. `build_oxt.py` fills the `@...@` markers from `i18n/strings.json` |
| `extension/basic/Activation.bas` | Basic code for the button and the per-mode colors of the Start Center and the area around the page |
| `extension/launcher/` | `ribbonize-env.sh` sets the variables, `open-libreoffice.sh` is used by the launchers, `restart.sh` reopens LibreOffice |
| `build_oxt.py` | Builds `dist/Ribbonize.oxt` |
| `system-hook.sh` | System-wide setup (sudo) |
| `microsoft-fonts.sh` | Microsoft fonts installer (per user) |

## License

[Mozilla Public License 2.0](LICENSE), the same license as LibreOffice. Maintained by [lukasborges](https://github.com/lukasborges).
