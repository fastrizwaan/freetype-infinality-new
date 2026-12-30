# Better font rendering for FreeType 2.14

Better looking text on Fedora, including Silverblue. Two styles are recommended,
both for light and dark mode:

* **`linux`**: slight hinting, darker thin strokes and RGB smoothing. Letters stay
  where they are. One of the Infinality styles, ported to FreeType 2.14.
* **`macos`**: natural letter shapes with heavier strokes, in grayscale. Uses the
  FreeType patch from [Clearstem](https://github.com/aurora-silicon/clearstem).

The classic **`infinality`** look and its other styles are included too.

![Stock, infinality, linux and macos rendering in light and dark](comparison.png)

**Status:** built on Fedora 45, x86_64, with FreeType 2.14.3. The styles have
been tested per program. The installation for the whole system has only been
checked with a dry run so far.

* [Quick start](#quick-start): install, choose a style, reboot, check
* [Try it first](#try-it-first), without changing the system
* [Commands](#commands)
* [Styles](#styles)
* [How it works](#how-it-works)
* [Which programs change](#which-programs-change)
* [Flatpak apps](#flatpak-apps)
* [Updates](#updates) and [removal](#removal)
* [Problems](#problems)
* [Fine tuning](#fine-tuning)
* [Private GTK 4 builds (experimental)](#private-gtk-4-builds-experimental)
* [Technical notes](#technical-notes)

## Quick start

You need Fedora and `podman`. To test the styles before changing the system, see
[Try it first](#try-it-first).

### 1. Install

    git clone https://github.com/fastrizwaan/freetype-infinality-new
    cd freetype-infinality-new
    ./install.sh --system

This builds the packages in a container, installs the `infinality` command into
`~/.local/bin` and replaces the system's FreeType package. It asks for your
password. If it shows an error, don't go on with the next steps.

### 2. Choose a style

    ~/.local/bin/infinality style linux

or

    ~/.local/bin/infinality style macos

This also sets the hinting that the style needs and remembers your previous
settings.

### 3. Reboot

    systemctl reboot

### 4. Check it

    ~/.local/bin/infinality status

Both style lines should show your style, and the system library should say
`(patched)`. If not, see [Problems](#problems).

### 5. Turn it on for Flatpak apps

Flatpak apps have their own FreeType, so they need one more step:

    ~/.local/bin/infinality flatpak on all       # all installed apps
    ~/.local/bin/infinality flatpak on APP       # or a single app

Close and reopen the apps afterwards. More about this in
[Flatpak apps](#flatpak-apps).

### Changing the style later

    infinality style macos

Then log out and in again. If you use Flatpak apps, also repeat step 5.

## Try it first

    ./install.sh

Without `--system`, this only installs the `infinality` command and a private copy
of the library in `~/.local/lib/infinality`. It doesn't need root, and your
programs look the same as before.

Close the program completely before each try. If it is still running, the command
may only open another window of the old process.

**`linux`, `infinality` and the other Infinality styles** need slight hinting,
which is GNOME's default:

    infinality try linux firefox
    infinality try infinality firefox

**`macos`** needs hinting turned off, otherwise most fonts don't change at all.
For a test, do this by hand:

    gsettings set org.gnome.desktop.interface font-hinting none
    gsettings set org.gnome.desktop.interface font-rendering manual
    infinality try macos firefox

and afterwards go back to GNOME's defaults:

    gsettings set org.gnome.desktop.interface font-hinting slight
    gsettings set org.gnome.desktop.interface font-rendering automatic

To compare with normal rendering, use `infinality try off firefox`.

## Commands

| command                                | what it does                                    |
|----------------------------------------|-------------------------------------------------|
| `infinality status`                    | show what is active                             |
| `infinality list`                      | list all styles                                 |
| `infinality try STYLE COMMAND...`      | run one program with a style, or with `off`     |
| `infinality style STYLE`               | use a style from the next login on              |
| `infinality off`                       | normal rendering, and your old settings back    |
| `infinality flatpak on\|off all`       | the same for all installed Flatpak apps         |
| `infinality flatpak on\|off APP...`    | the same for some Flatpak apps                  |
| `./install.sh`                         | install the command and the private library      |
| `./install.sh --system`                | also replace the system's FreeType package      |
| `./install.sh --remove`                | undo everything                                 |

Log out and in again after `infinality style` or `infinality off`.

## Styles

| style         | look                                                          |
|---------------|---------------------------------------------------------------|
| `linux`       | darker than normal, letters stay where they are, RGB          |
| `macos`       | natural shapes, heavier strokes, softer edges, grayscale      |
| `infinality`  | crisp and even strokes with RGB, close to the 2013 look       |
| `default`     | the original `DEFAULT`: `infinality`, slightly sharper        |
| `ultimate3`   | a light touch, close to normal rendering                      |
| `shove`       | strokes always moved to whole pixels: sharpest, least natural |
| `osx`         | *Infinality's* old imitation of macOS; not the same as `macos`|

The others are variations: `nudge`, `push` and `sharpened` move or sharpen the
strokes more or less, `ultimate1` to `ultimate5` differ in smoothing, and
`ubuntu`, `ipad`, `classic`, `vanilla` and the `windows...` styles imitate other
systems or do less.

**Which one?** Start with `linux` or `macos`:

* `linux` for text that stays sharp on ordinary 1080p and 1440p screens, with RGB
  where the program can do it.
* `macos` for the most natural letter shapes and heavier text. It gets better the
  more pixels a screen has.
* `infinality` if you want strokes to be moved onto the pixels. It is sharper than
  `linux`, but changes the letters a little.

## How it works

FreeType is the library that turns the outline of a letter into pixels. At small
sizes a stroke is only about one pixel wide and rarely falls exactly onto the
pixels, so it becomes gray and blurry. There are two opposite ways to solve this.
`linux` lies in between: it works like `infinality`, but without moving strokes.

| | `macos` | `infinality` |
|---|---|---|
| idea               | keep the shape, add weight    | fit the letter to the pixels |
| hinting            | off                           | slight                       |
| strokes            | made a little thicker         | moved and widened to line up with pixels |
| smoothing          | grayscale                     | RGB where the program can do it, else grayscale |
| result             | true to the font, softer      | sharper, slightly changed shapes |

### How `macos` works

1. **Hinting is turned off**, so letters keep the shape that the designer drew.
2. **Strokes get thicker before drawing.** Thin strokes look pale when they are
   spread over several pixels. Clearstem's patch moves the outline outwards a
   little, which is called *stem darkening*.
3. **The amount depends on the text.** Small text gets more, large text little
   or nothing. Fonts that are already bold get less, and so do letters with many
   parts, such as complex Chinese characters, so that they don't fill up.
4. **The spacing stays the same.** Only the ink grows, so lines don't reflow.

In a test with 10 pt text, this made the text about 23% heavier, equally in light
and dark mode. For FreeType's CFF fonts (most `.otf` files), the style turns on
the stem darkening that FreeType already has.

Clearstem can also correct the brightness of text separately for light and dark
backgrounds, in GTK 4 and Cairo. This isn't part of the `macos` style; see
[Private GTK 4 builds](#private-gtk-4-builds-experimental).

### How `infinality` works

1. **Vertical fitting.** FreeType's auto-hinter fits the letters to the pixel
   rows, so that baselines and horizontal strokes are sharp. Infinality also
   rounds the height of these strokes to whole pixels.
2. **Three times the width.** Every pixel of an LCD screen consists of a red, a
   green and a blue part. The letter is drawn with three times the horizontal
   resolution, one value for each part.
3. **Horizontal alignment.** Infinality looks for the vertical strokes in this
   picture. It shifts and stretches the letter a little so that they line up with
   whole pixels. This is what makes the text crisp. How far it goes depends on
   the style: `shove` goes all the way, `infinality` a quarter, `linux` not at
   all. Some fonts, such as Arial, Verdana and Liberation Sans, have their own
   tuned values.
4. **Filters.** A smoothing filter removes most of the colored edges. Depending on
   the style, other filters darken thin strokes, sharpen, remove color fringes or
   change contrast and gamma.
5. **Grayscale.** If a program asks for grayscale text, the three values of each
   pixel are averaged at the end. The original Infinality did nothing in this
   case; the port does it because GTK 4 only uses grayscale.

Italic, rotated and very large text is not aligned, since it would be distorted.

### How `linux` differs from `infinality`

`linux` does the same, except for step 3: vertical strokes are not moved or
stretched, so the letters keep more of their shape and look a little softer. It
darkens thin strokes as much as `infinality`. Its RGB filter is narrower, which
can leave slightly more color at the edges, and there is no extra sharpening.

### How a style is switched on

Both patches do nothing until an environment variable is set, so the patched
library draws exactly like Fedora's when no style is active. `infinality style`
writes

* `~/.config/environment.d/10-infinality.conf` with the variable
  (`INFINALITY_FT=...`, or `CLEARSTEM_DARKEN=...` for `macos`)
* `~/.config/fontconfig/conf.d/60-infinality.conf` with hinting and RGB; your
  fonts are not changed
* for `macos`, also GNOME's hinting, rendering and antialiasing settings. The old
  values are kept in `~/.config/infinality-gnome-settings`

If you have a `~/.config/environment.d/freetype.conf` with `FREETYPE_PROPERTIES`,
it is renamed, because it could make text darker a second time. `infinality off`
brings it back.

## Which programs change

| programs                              | `macos` | Infinality | RGB                     |
|---------------------------------------|---------|------------|-------------------------|
| GTK 3 apps, Fedora's Firefox          | yes     | yes        | yes (Infinality styles) |
| GTK 4 apps (Files, Settings, ...)     | yes     | yes        | no, GTK 4 can't do it   |
| WebKitGTK pages                       | yes     | yes        | see below               |
| Flatpak apps                          | after [turning it on](#flatpak-apps) | same | depends on the app |
| Chrome, Electron apps                 | no      | no         | they contain their own FreeType |

Other programs work if they use the system's FreeType.

WebKitGTK shows Infinality styles in grayscale by default. It uses RGB if GNOME's
font rendering is set to manual, with hinting still on:

    gsettings set org.gnome.desktop.interface font-rendering manual

Firefox and WebKitGTK ignore Infinality styles while hinting is off, so go back to
slight hinting when you switch from `macos` by hand.

## Flatpak apps

They use the FreeType of their runtime, so the system package does not reach
them. The library can be passed in to all of them or to some:

    infinality flatpak on all
    infinality flatpak off all
    infinality flatpak on org.gnome.TextEditor
    infinality flatpak on gnome          # all apps on the GNOME runtime
    infinality flatpak off org.gnome.TextEditor

Choose a style with `infinality style` first, and run `flatpak on` again after
changing it, or after installing new apps: `all` means the apps installed at that
moment. Each app gets its own setting, because a single global one would also reach
apps whose runtime cannot load the library, and would replace library paths that
apps set themselves. Apps whose runtime cannot load the library are skipped.

These apps then use this copy of FreeType instead of the one in their runtime,
which is often newer. They also miss the runtime's FreeType fixes until you turn
it off or rebuild.

## Updates

The replaced package stays at its version: **Fedora's FreeType updates, including
security fixes, do not arrive by themselves.** When there is a new one:

    ./install.sh --remove                # then update and reboot
    ./build.sh
    ./install.sh --system
    infinality style linux               # or macos; and 'flatpak on', if used
    systemctl reboot

`build.sh` takes Fedora's source package for the installed version, adds the
patches and builds it in a container.

## Removal

    ./install.sh --remove

Then reboot. If the system does not start properly on Silverblue, choose the
previous entry in the boot menu and run `rpm-ostree rollback`.

## Problems

* **Nothing changes.** Close the program completely; some keep running in the
  background (for Files: `nautilus -q`). With `macos`, check that hinting is off:
  `gsettings get org.gnome.desktop.interface font-hinting` must say `'none'`.
* **No RGB in a GTK 4 app.** GTK 4 always draws grayscale text, whatever GNOME
  Tweaks says.
* **`infinality: command not found`.** Use `~/.local/bin/infinality`, or log in
  again so that `~/.local/bin` is in the `PATH`.
* **`NOT patched` in `infinality status`.** The system package isn't installed
  yet, or you haven't rebooted since. `infinality try` works anyway.

## Fine tuning

Every Infinality setting can be changed with a variable of the same name as in the
old patches. For example, to align strokes more strongly:

    INFINALITY_FT_STEM_ALIGNMENT_STRENGTH=60 infinality try infinality firefox

| variable (`INFINALITY_FT_...`)       | values         | effect                          |
|--------------------------------------|----------------|---------------------------------|
| `STEM_ALIGNMENT_STRENGTH`            | 0 to 100       | shift strokes onto whole pixels |
| `STEM_FITTING_STRENGTH`              | 0 to 100       | stretch letters to do the same  |
| `AUTOHINT_VERTICAL_STEM_DARKEN_STRENGTH`   | 0 to 100 | darken thin vertical strokes    |
| `AUTOHINT_HORIZONTAL_STEM_DARKEN_STRENGTH` | 0 to 100 | darken thin horizontal strokes  |
| `WINDOWS_STYLE_SHARPENING_STRENGTH`  | 0 to 100       | sharpen horizontal edges        |
| `FRINGE_FILTER_STRENGTH`             | 0 to 100       | remove color fringes            |
| `BRIGHTNESS`, `CONTRAST`             | -100 to 100    |                                 |
| `FILTER_PARAMS`                      | `"11 22 38 22 11"` | weights of the RGB filter   |
| `NO_GRAYSCALE`                       | 0 or 1         | leave grayscale text alone      |
| `AUTOHINT_INCREASE_GLYPH_HEIGHTS`    | 0 or 1         | taller small letters at 6 to 14 pixels |

To keep a setting, add it to `~/.config/environment.d/10-infinality.conf`; it is
overwritten by the next `infinality style`.

## Private GTK 4 builds (experimental)

`gtk4/` builds changed copies of GTK 4 for single programs. The system's GTK is
not touched. You don't need them for the styles above. The first build downloads
a lot and takes several minutes; repeat it after a GTK update. Run `./install.sh`
first, and close the program before starting it.

**RGB text**, which GTK 4 lacks:

    gtk4/build.sh rgb
    gtk4/run-rgb COMMAND                 # with the infinality style
    gtk4/run-rgb -s linux COMMAND

Rotated and some masked text stays grayscale. Text on see-through windows can
show colored fringes.

**Clearstem's own GTK 4 patch**, with the settings of its presets. It corrects the
brightness of text for light and dark backgrounds. Turn hinting off as for
`macos`:

    gtk4/build.sh clearstem
    gtk4/run-clearstem COMMAND           # preset coretext
    gtk4/run-clearstem -m oled COMMAND   # or accurate, retina

How much heavier 10 pt text got, compared with plain text without hinting:

| | light mode | dark mode |
|---|---|---|
| `macos` style               | +23% | +23% |
| `run-clearstem` (coretext)  | +3%  | +46% |
| `run-clearstem -m oled`     | +36% | +15% |

`gtk4/clearstem-comparison.png` shows them side by side.

## Technical notes

* `patches/0001-infinality.patch` is the port, `patches/0002-clearstem.patch` is
  Clearstem's FreeType patch, unchanged. `patches/0003-darken-with-color-flag.patch`
  is a small addition to it: without it, Firefox and WebKitGTK get no heavier
  strokes. For other distributions, apply them in this order with `-p1`. They also
  apply to FreeType 2.15.0, but rendering with it has not been tested.
* fontconfig is not patched; the system's version is used.
* The port was compared with the original patches on FreeType 2.10.1: most glyphs
  are identical, with the same spacing. One bug is fixed: strokes could move in
  the wrong direction.
* New in the port: grayscale text, and variable fonts are recognised as bold or
  italic.
* `AUTOHINT_INCREASE_GLYPH_HEIGHTS` was requested by several styles, but had no
  effect in the original patches for FreeType 2.6 to 2.10. It is off by default.
* The old `truetype:interpreter-version=38` cannot come back this way: FreeType
  removed that code in 2.13.2. The port uses the auto-hinter instead.
* `tests/` has the programs used for checking: random glyphs under the address and
  undefined behaviour sanitizers, threads, and sample pictures.

## Credits and licenses

* Infinality was made by Infinality and continued as infinality-ultimate by
  bohoomil and others. The port is based on pdeljanov's infinality-remix.
  `patches/0001-infinality.patch` follows FreeType's license (FTL or GPLv2).
* [Clearstem](https://github.com/aurora-silicon/clearstem) is under the MIT
  license, see `patches/LICENSE.clearstem`.
* `gtk4/gtk4-lcd-text.patch` follows GTK's license (LGPLv2.1 or later).
