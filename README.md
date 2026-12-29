# Better font rendering for FreeType 2.14

Two looks for current FreeType on Fedora, including Silverblue:

* **`macos`** (recommended): natural letter shapes with heavier stems, in light
  and dark mode. Uses the FreeType patch from
  [Clearstem](https://github.com/aurora-silicon/clearstem).
* **`infinality`**: the old Infinality styles, ported to FreeType 2.14.

`comparison.png` shows the styles side by side.

## Install

    ./install.sh                                   # no root; nothing changes yet

    # 'macos' needs hinting off; 'infinality style macos' does this by itself
    gsettings set org.gnome.desktop.interface font-hinting none
    gsettings set org.gnome.desktop.interface font-rendering manual
    nautilus -q                                    # it must not be running already
    infinality try macos nautilus --new-window

    # back to normal; also needed before trying the other styles
    gsettings set org.gnome.desktop.interface font-hinting slight
    gsettings set org.gnome.desktop.interface font-rendering automatic
    nautilus -q
    infinality try infinality nautilus --new-window

If you like it, use it everywhere:

    ./install.sh --system
    infinality style macos
    systemctl reboot

`infinality list` shows all styles. The main ones:

| style        | look                                                             |
|--------------|------------------------------------------------------------------|
| `macos`      | Clearstem: no hinting, grayscale, natural shapes, heavier stems  |
| `infinality` | the classic look with RGB, closest to the 2013 screenshots       |
| `linux`      | darker and crisper                                               |
| `ultimate3`  | very light touch, close to stock                                 |

After changing the style, log out and in again. `infinality status` shows what
is active.

## RGB text in GTK 4 apps (experimental)

GTK 4 itself only draws grayscale text. `gtk4/` has a patch that adds RGB text,
used through a private copy of GTK for one program at a time:

    gtk4/build.sh            # already done once; repeat after a GTK update
    gtk4/run-rgb vite
    gtk4/run-rgb -s linux vite

Quit the program first. Rotated text and text in some faded or masked areas
stays grayscale. Text on see-through windows can show colour fringes. Pages in
WebKit apps also stay grayscale, because WebKit draws them itself.

### Clearstem's GTK 4 patch

The same method with Clearstem's own GTK 4 patch and the settings of its presets
(grayscale text, brightness corrected for light and dark backgrounds):

    gtk4/build.sh clearstem
    gsettings set org.gnome.desktop.interface font-hinting none
    gsettings set org.gnome.desktop.interface font-rendering manual
    gtk4/run-clearstem vite              # preset coretext
    gtk4/run-clearstem -m oled vite      # or accurate, retina

Undo the settings with `font-hinting slight` and `font-rendering automatic`.

## Flatpak apps

They use the FreeType of their runtime, so the system package does not reach
them. The library can be passed in for each app:

    infinality flatpak on org.gnome.TextEditor
    infinality flatpak on gnome          # all apps on the GNOME runtime
    infinality flatpak off org.gnome.TextEditor

These apps then use this copy of FreeType 2.14.3 instead of the one in their
runtime (often 2.15.0), so they also miss the runtime's FreeType fixes until you
turn it off or rebuild. Apps whose runtime cannot load the library are skipped.

Run `flatpak on` again after changing the style. Chrome, Electron apps and
others that contain their own FreeType cannot be changed.

## Remove

    ./install.sh --remove

If the system does not start properly, choose the previous entry in the boot
menu, then run `rpm-ostree rollback`.

## Updates

The replaced package stays at this version: **Fedora's FreeType updates,
including security fixes, do not arrive by themselves.** When there is a new one:

    ./install.sh --remove                # then update and reboot
    ./build.sh && ./install.sh --system
    infinality style macos               # and 'flatpak on', if used; reboot

`build.sh` takes Fedora's source package for the installed version, adds the two
patches and builds it in a container.

## Licenses

`patches/0001-infinality.patch` changes FreeType and follows its license (FTL or
GPLv2). It is based on the infinality-ultimate patches by Infinality, bohoomil
and others, by way of pdeljanov's infinality-remix. The Clearstem patches are
MIT, see `patches/LICENSE.clearstem`. `gtk4/gtk4-lcd-text.patch` changes GTK and
follows its license (LGPLv2.1 or later).

## Details

* `patches/0001-infinality.patch`: the port. Does nothing unless `INFINALITY_FT`
  (or an `INFINALITY_FT_*` variable, same names as before) is set.
  `INFINALITY_FT_NO_GRAYSCALE=1` leaves grayscale text alone.
* `patches/0002-clearstem.patch`: Clearstem's FreeType patch, unchanged. Its
  Cairo and GTK patches are not included.
* Both also apply to FreeType 2.15.0.
* New compared with the original: grayscale text is handled too, because GTK 4
  uses only that; variable fonts are recognised as bold or italic.
* One bug of the original is fixed: stems could move in the wrong direction.
* `INFINALITY_FT_AUTOHINT_INCREASE_GLYPH_HEIGHTS=1` makes small letters taller at
  6 to 14 pixels. Several styles asked for this, but it had no effect in the
  original patches for FreeType 2.6 to 2.10, so it is off unless you set it.
* The old `truetype:interpreter-version=38` cannot come back this way: FreeType
  removed that code in 2.13.2. The port uses the auto-hinter instead.
