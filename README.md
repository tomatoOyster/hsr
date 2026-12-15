# hsr

`hsr` is a tiny ASCII high-speed train that glides across your terminal. It is
a modern, dependency-free take on the classic `sl` joke: type `hsr`, watch a
bullet train pass, and get your shell back.

![hsr running in a terminal](screenshot.png)

## HSR 3

HSR 3 includes both terminal implementations and the Flutter Android app:

- C++11 terminal build (`hsr.cpp`, `hsr.exe`)
- Dart terminal port (`hsr.dart`)
- Flutter Android app (split APKs in the GitHub Release)
- C++/Dart CLI: carriage length `-cl`, improved train details, and the hidden `-Z186` badge
- Android app: settings persistence, 5 themes, glass settings panel, landscape
  lock, train-height position, 10-tap `重来` easter egg, and an optional CC0
  train sound

The terminal builds still have no sound output; the bundled sound is only in
the Android app.

`hsr` exits automatically after the train has gone. Press `Ctrl+C` to stop it
early; the terminal is restored either way.

## Versioning

Releases use plain integer versions: `1`, `2`, `3`, and so on. Each release
increments the version by one, regardless of the size of the change. The
current release is version `3`.

## Styles

The styles are ASCII interpretations inspired by real high-speed trains, not
exact scale drawings.

![hsr train styles](screenshot-styles.png)

| `-y` | Style | Character |
| --- | --- | --- |
| `1` | streamliner (default) | The original train, now with a pantograph and overhead catenary |
| `2` | CR400AF-style | Sharper nose, wider cab glazing, bold lower livery band |
| `3` | CRH380A / E5-style | Extra-long, low nose; windows set further back |
| `4` | TGV Duplex-style | Tall double-decker body with two window rows |

Style 1 is the default. Style 1 is the only style with the pantograph and
catenary overlay.

## Features

- Pure C++11 with no third-party libraries or headers
- ASCII characters only
- Adapts the train length to the terminal width
- Four selectable train silhouettes with `-y`
- Pantograph, overhead wire, and masts on style 1
- Mirrored train and speed lines for `-z`
- Repeat the animation with `-x`
- Add passenger cars with `-c` and freight cars with `-hc`
- Set carriage length with `-cl`
- Adjust the speed with `-d`
- Works on Termux, Linux, macOS, and Windows
- Restores the cursor, screen, and terminal mode on exit or interruption
- Uses ANSI escape sequences where available, with a Win32 console fallback
  for older Windows consoles

## Build

### Termux

```sh
pkg install clang make
cd hsr
make CXX=clang++
./hsr
```

Install it into Termux's `$PREFIX/bin`:

```sh
make CXX=clang++ install
hsr
```

Or use the convenience script, which compiles and installs in one step:

```sh
bash termux/build.sh
hsr
```

### Linux / macOS

```sh
make
./hsr
sudo make install
```

On macOS or a system where `c++` is not configured, use `make CXX=clang++`.

`PREFIX` defaults to `/usr/local`. In Termux, the environment already sets
`PREFIX` to `$PREFIX`, so `make install` installs to `$PREFIX/bin`.

### Windows

With MSYS2/MinGW-w64:

```powershell
g++ -std=c++11 -O2 hsr.cpp -o hsr.exe
.\hsr.exe
```

Or use the Makefile from a MinGW environment:

```powershell
mingw32-make
.\hsr.exe
```

Windows 10 or later (Windows Terminal or a VT-enabled console) is recommended.
If VT sequences are unavailable, `hsr` falls back to direct console drawing.

### Dart CLI

The Dart terminal port uses the same command-line options:

```sh
dart run hsr.dart
dart run hsr.dart -y 2 -x 3 -c 2 -hc 2 -cl 40 -d 8 -z
```

Only the Dart standard library is required.

### Android app

The Flutter Android source is in `flutter_app/`. Build split APKs with:

```sh
cd flutter_app
flutter pub get
flutter build apk --release --split-per-abi
```

See [`flutter_app/README.md`](flutter_app/README.md) for the app settings and
features. The app supports Android 7.0 (API 24) and newer.

## Usage

```sh
hsr             # style 1, right to left
hsr -y 2        # CR400AF-style
hsr -y 3        # long-nose style
hsr -y 4        # double-decker style
hsr -z -y 2     # any style, left to right
hsr -x 5        # repeat the crossing 5 times
hsr -c 5 -hc 5  # append 5 passenger cars and 5 freight cars
hsr -d 10       # run at speed level 10
hsr -g          # mute switch
```

By default the train enters from the right and exits on the left. `-z` mirrors
the whole train and the speed lines and sends it the other way:

![hsr -z running in a terminal](screenshot-z.png)

### Options

| Option | Description | Default |
| --- | --- | --- |
| `-y STYLE` | Train style, `1` through `4` | `1` |
| `-z` | Mirror the train and send it left to right | off |
| `-x COUNT` | Repeat the crossing `COUNT` times (`1`–`1000000000`) | `1` |
| `-c COUNT` | Append `COUNT` passenger cars (`0`–`999`) | `0` |
| `-hc COUNT` | Append `COUNT` freight cars (`0`–`999`) | `0` |
| `-cl LENGTH` | Carriage length (`8`–`999` columns) | `28` |
| `-d SPEED` | Speed level `1`–`10`; `5` is the original speed | `5` |
| `-g` | Mute switch; audio output is not implemented in this build | off |
| `-Z186` | Hidden easter egg: show the Z186 badge | off |

Passenger cars are added first, then freight cars. Carriages are appended to
the lead train; with enough cars the train becomes longer than the terminal and
simply keeps crossing it. Speed level `10` is about twice as fast as the
default, and level `1` is about one fifth of it.

Sound is not implemented in the C++/Dart terminal builds, so `-g` is accepted
as a reserved mute switch there. The Android app includes a bundled train
sound with its own mute controls.

The valid styles are `1` through `4`. Invalid or missing arguments print a
short usage message. The program exits after the final pass. On a terminal too
small for the selected style it switches to a compact one-line train.

## How it works

`hsr` builds each train procedurally from a small set of style parameters:
nose length, window rows, livery pattern, body height, and wheel symbol. The
number of windows is chosen from the current terminal width, so a train fits
both a phone-sized Termux window and a large desktop terminal. Style 1 also
draws a pantograph, a catenary wire, and simple masts. With `-z`, the train
geometry is mirrored, while readable glyphs such as windows, wheels, and the
badge are restored after mirroring. `-c` and `-hc` append separate carriages
behind the lead train, and `-x` restarts the animation for each pass. Speed
level `5` keeps the original pace; other levels scale both the train movement
and the scrolling speed lines.

Each frame is rendered into an in-memory character canvas and written as one
screen update. On POSIX systems the program uses `termios` and `ioctl`; on
Windows it uses the console API and, when possible, virtual terminal
processing. A signal handler only sets a stop flag; the main loop performs the
actual terminal restoration.

## Termux packaging

`hsr` is not in the official Termux repository yet. `termux/build.sh` is a
local build/install helper, not an official `termux-packages` recipe.

The program is a good fit for a future package: it has no runtime
dependencies, builds with `clang++`, and installs a single executable as
`$PREFIX/bin/hsr`. Submitting it will require a recipe in
[termux/termux-packages](https://github.com/termux/termux-packages) with a
source archive URL, checksum, maintainer, and MIT license metadata.

## Project layout

```text
hsr/
├── hsr.cpp          # C++ terminal implementation (MIT)
├── hsr.dart         # Dart terminal implementation (CC BY-NC 4.0)
├── Makefile         # C++ build and install
├── LICENSE          # MIT license for the C++ implementation
├── LICENSE-DART     # CC BY-NC 4.0 for Dart and the Flutter app
├── LICENSING.md     # license scope and third-party notices
├── README.md
├── READMECN.md
├── screenshot.png
├── screenshot-z.png
├── screenshot-styles.png
├── flutter_app/     # Flutter Android app source and tests
└── termux/
    └── build.sh     # local Termux build/install helper
```

## License

The C++ implementation is licensed under MIT. See [LICENSE](LICENSE).

The Dart implementation and Flutter Android app are licensed under Creative
Commons Attribution-NonCommercial 4.0 International (CC BY-NC 4.0). See
[LICENSE-DART](LICENSE-DART) and [LICENSING.md](LICENSING.md).
