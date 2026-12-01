# GambiarraInfinite V4.3 for Linux (x64)

Native Linux (`x86_64`) distribution of **GambiarraInfinite V4.3** (Electron + native `opencode-cli`), running without Wine and without `root`/`sudo`.

> Source code is not published in this repository; releases are distributed via [GitHub Releases](https://github.com/mtournament/GambiarraInfiniteLinux/releases/latest) alongside the installer script above.

## Quick Install

```bash
curl -fsSL https://raw.githubusercontent.com/mtournament/GambiarraInfiniteLinux/main/install.sh | bash
```

Or download the `.run` installer directly from [Releases](https://github.com/mtournament/GambiarraInfiniteLinux/releases/latest):

```bash
chmod +x GambiarraInfinite-4.3.0-linux-x64.run
./GambiarraInfinite-4.3.0-linux-x64.run
```

### Usage

```bash
gambiarra-infinite                 # launch the GUI
gambiarra-infinite --cli           # launch the terminal CLI / TUI
gambiarra-infinite --version       # show installed version and build number
gambiarra-infinite --check-update  # check GitHub Releases for a newer build
gambiarra-infinite --update        # download, verify SHA-256, and update in place
```

### Installer Options

Both `install.sh` and the `.run` installer support:

- `--prefix DIR` — custom install directory (default: `~/.local/share/gambiarra-infinite`)
- `--bin DIR` — custom launcher directory (default: `~/.local/bin`)
- `--no-desktop` — skip creating the desktop menu entry and icon
- `--check` — compare installed version/build against the installer or latest release
- `--force` — allow reinstalling or downgrading
- `--uninstall` — remove the installed application files (preserves user data)

User data, sessions, keys, and providers are stored in `~/.config/ai.larpcode.desktop.dev` and preserved across updates and uninstalls.
