# Ribbonize

![LibreOffice Writer with Ribbonize](docs/screenshot.png)

Ribbonize makes LibreOffice on Linux look like Microsoft 365, in light and dark mode. It works on GNOME, KDE, XFCE and other desktops.

## Requirements

LibreOffice with its GTK 3 plugin and Python support:

```bash
sudo dnf install libreoffice-gtk3    # Fedora
sudo apt install libreoffice-gtk3 libreoffice-script-provider-python    # Debian, Ubuntu
```

The Flatpak and Snap versions of LibreOffice are not supported.

## Install

1. Download `Ribbonize.oxt` from the [latest release](https://github.com/lukasborges/ribbonize/releases/latest).
2. In LibreOffice, open **Tools → Extension Manager → Add** and pick the file.
3. Restart LibreOffice and answer **Yes** when it asks to use the Ribbon look.

LibreOffice restarts once more and opens with the new look, whether you start it from the menu, by opening a file or from the terminal.

## Turning it on or off

Go to **Tools → Options → LibreOffice → Ribbon look**, check or uncheck **Use the Ribbon look** and click **OK**. The change applies the next time LibreOffice starts.

To uninstall, turn the look off first, then remove the extension in the Extension Manager.

## Dark mode

LibreOffice follows the system's light or dark mode when it starts. After switching the mode, close and reopen LibreOffice.

In dark mode, keep **Tools → Options → View → Icon theme** on **Automatic**, or the icons will be hard to see.

## Microsoft fonts (optional)

Documents made in Microsoft Office often use Calibri, Arial or Times New Roman. To install these fonts for your user, download [microsoft-fonts.sh](microsoft-fonts.sh) and run it (it needs `cabextract`):

```bash
bash microsoft-fonts.sh
```

Without them, LibreOffice uses look-alike fonts with the same sizes, so the page layout stays the same.

## Known limits

- If another program starts LibreOffice, the look may be missing until you close LibreOffice and open it again from the menu.
- The colorful version of Microsoft 365, with a blue tab strip, is not available.

## License

Licensed under the [MPL-2.0](LICENSE).
