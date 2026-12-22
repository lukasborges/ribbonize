# Ribbonize

![LibreOffice Writer with Ribbonize](docs/screenshot.png)

A LibreOffice extension that gives LibreOffice on Linux the look of Microsoft 365, in light and dark mode:

- tabbed interface (ribbon) by default;
- neutral ribbon, active tab in the Microsoft 365 accent color and flat buttons;
- gray canvas around the page and Start Center colors that follow light or dark mode.

It works on any desktop (GNOME, KDE, XFCE...). The theme uses GTK3 only, with no Qt and no other theme required.

## Install

1. Download `Ribbonize.oxt` from the [latest release](https://github.com/lukasborges/ribbonize/releases/latest) (or build it with `python3 build_oxt.py`, which writes `dist/Ribbonize.oxt`).
2. In LibreOffice: **Tools → Extension Manager → Add** and pick `Ribbonize.oxt`.
3. Restart LibreOffice. It asks once whether to use the Ribbon look; answer **Yes** and it restarts with the new look.

The look comes from a GTK theme, which LibreOffice picks before it loads extensions, hence the restart. Turning it on creates, for the current user only and without sudo:

- `~/.local/share/themes/Ribbonize`: the GTK theme;
- `~/.local/share/ribbonize/`: the script that picks light or dark mode when LibreOffice starts;
- `~/.local/share/applications/libreoffice-*.desktop`: launchers that open LibreOffice through that script, for the system menu and for double-clicking files;
- `~/.local/bin/libreoffice`, `soffice`, `lowriter`...: the same for LibreOffice started from a terminal. `~/.local/bin` comes before `/usr/bin` in the usual PATH (Fedora, Debian, Ubuntu...); on some systems it only joins the PATH at the next login.

Launchers or commands with those names that the user had already customized are left alone and listed.

## Turning it on or off

The **Ribbon look** button turns the look on or off, and offers to restart LibreOffice. It is on the **Extension** tab of the tabbed interface, and under **Tools → Add-Ons** in the menu interface. Turning it off deletes only what turning it on created.

To uninstall, turn the look off first, then remove the extension in the Extension Manager.

## Dark mode

The mode comes from the system preference (the `org.freedesktop.appearance` portal, or `gsettings`) and is read every time LibreOffice starts. To switch modes, close LibreOffice and open it again.

The icon theme stays on LibreOffice's automatic choice, which uses light icons in dark mode. A fixed icon theme picked in Tools → Options, such as Colibre, does not switch by itself, and its icons are hard to see in dark mode.

## Languages

Every text in the extension lives in `i18n/strings.json`, one block per language: the name, the description, the button label and the on and off messages. There are 18 languages today: English, Brazilian and European Portuguese, Spanish, French, German, Italian, Dutch, Polish, Russian, Ukrainian, Czech, Turkish, Swedish, Japanese, Korean, and Simplified and Traditional Chinese.

The extension looks for the exact interface language (`pt-BR`), then the language without its region (`pt`), and falls back to English. To add a language, copy the `en-US` block, change its key to the language code (`ca`, `el`, `hu`...) and translate the seven texts. `build_oxt.py` refuses a block with a missing text. Apart from Brazilian Portuguese, the translations have not been reviewed by native speakers yet.

## Optional

### For every user of a computer

The look only applies to users who turned it on. An administrator can apply it to every user, and to every way of starting LibreOffice:

```bash
sudo ./system-hook.sh install
```

The script copies the theme to `/usr/share/themes/Ribbonize` and writes the same variables to `program/ooenv`, a file that LibreOffice's `soffice` script reads before starting the program. A LibreOffice update keeps that file, because no package owns it. To undo:

```bash
sudo ./system-hook.sh remove
```

### Microsoft fonts

Their license does not allow redistribution, so the fonts are not part of the extension. This script downloads the original installers (from the corefonts and mscorefonts2 projects on SourceForge), checks the SHA-256 of each one and installs the fonts into `~/.local/share/fonts/msttcore`, without sudo:

```bash
./microsoft-fonts.sh
```

It needs `cabextract`. Without these fonts, LibreOffice uses Carlito and Caladea, which have the same metrics as Calibri and Cambria.

## Known limits

- **Inactive tabs:** their labels use the same color as the rest of the interface text, so the blue tab strip with white labels of the Microsoft 365 Colorful theme is not possible.
- **Sidebar:** LibreOffice paints the gray square behind each section's options button itself, and the theme cannot reach it.
- **XWayland:** LibreOffice runs through XWayland (`GDK_BACKEND=x11`). On native Wayland it redraws the hovered active tab without its active state, so the tab vanishes or gets a double border.
- **First program opened:** all LibreOffice programs run in one process, and the first one opened decides the look of the others. If LibreOffice is opened some other way, without the theme (another program calling it by its full path, for example), the programs opened after it have no theme either.
- **Flatpak and Snap:** these builds do not use the system launchers and are not supported.

## Layout

| Path | Contents |
|---|---|
| `theme/Ribbonize/gtk-3.0/` | GTK3 theme. `ribbonize.css` holds the rules; `gtk.css` (light) and `gtk-dark.css` (dark) hold the colors and import the Adwaita theme built into GTK. |
| `i18n/strings.json` | The extension's texts in each language. |
| `extension/description.xml`, `extension/registry/` | LibreOffice defaults: tabbed interface, ribbon without the module blue, buttons and the start-up event. The `@...@` markers are filled from `i18n/strings.json`. |
| `extension/basic/Activation.bas` | The on/off button and the per-mode colors (Start Center, canvas around the page), in Basic. Becomes the `Ribbonize` library in the `.oxt`. |
| `extension/launcher/` | `ribbonize-env.sh`, which picks the mode and sets the variables; `open-libreoffice.sh`, used by the launchers; `restart.sh`, which reopens LibreOffice after it closes. |
| `build_oxt.py` | Builds `dist/Ribbonize.oxt`, with the translated texts and the generated `Translations` Basic module. |
| `system-hook.sh` | Optional system-wide hook (sudo). |
| `microsoft-fonts.sh` | Optional Microsoft fonts installer (per user). |

## License

[Mozilla Public License 2.0](LICENSE), the same license as LibreOffice. Published by [lukasborges](https://github.com/lukasborges).
