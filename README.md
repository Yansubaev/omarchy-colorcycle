# omarchy-colorcycle

Animated color-cycling pixel art wallpaper for [Omarchy](https://omarchy.org), with Mark Ferrari's scenes from Joseph Huckaby's [Canvas Cycle](http://www.effectgames.com/demos/canvascycle/) demo.

- Palette cycling runs in a fragment shader, including BlendShift for smooth transitions
- Integer pixel scaling, cropped to fill the screen
- Picks scenes by time of day (morning, day, evening, night) and rotates every 20 minutes
- Draws above the stock background, so disabling the plugin brings your wallpaper back

## Install

```sh
omarchy plugin add https://github.com/Yansubaev/omarchy-colorcycle --enable
python3 ~/.config/omarchy/plugins/ians.colorcycle/tools/convert.py
omarchy restart shell
```

`convert.py` downloads the 35 scenes (~34 MB) and converts them into `~/.local/share/colorcycle/scenes`. It needs ImageMagick. The artwork isn't included in this repo because it's copyrighted.

## Usage

Double-click the desktop to switch to another scene.

```sh
omarchy-shell colorcycle next | prev | random | list | current | pause
omarchy-shell colorcycle set V29PM
```

The rotation interval and cycle speed are `rotateMinutes` and `speed` in `Service.qml`.

To rebuild the shader after editing `shaders/cycle.frag`:

```sh
/usr/lib/qt6/bin/qsb --glsl "100 es,120,150,330" -o shaders/cycle-v2.frag.qsb shaders/cycle.frag
```

## Credits

Artwork by [Mark Ferrari](https://www.markferrari.com/). Canvas Cycle and BlendShift by Joseph Huckaby (LGPL-3.0). The cycling logic is ported from Canvas Cycle's `palette.js`.

## License

LGPL-3.0
