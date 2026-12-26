![GitHub Release](https://img.shields.io/github/v/release/gaofengnan/scc-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/gaofengnan/scc-debian)

<img src="scc-logo.png" alt="scc" width="210" align="right">

# scc for Debian and Ubuntu

> Fork of [dariogriffo/scc-debian](https://github.com/dariogriffo/scc-debian) (MIT); the original packaging is by Dario Griffo. Served at [deb.gaofn.xyz](https://deb.gaofn.xyz) for Debian 12 (bookworm) and 13 (trixie).

This repository contains build scripts that produce **unofficial** Debian and
Ubuntu packages (`.deb`) of the latest [scc](https://github.com/boyter/scc)
release, hosted at [deb.gaofn.xyz](https://deb.gaofn.xyz).

scc (Sloc, Cloc and Code) is a very fast, accurate code counter: lines of
code, blanks and comments for over 300 languages, complexity estimates,
COCOMO/LOCOMO cost estimates, ULOC and DRYness, git history reports
(hotspots, change coupling, authors), an HTML report, and an MCP server
mode (`scc --mcp`).

```sh
scc
scc --by-file -w src/
scc --format json -o counts.json
```

Supported suites: Debian **bookworm, trixie, forky, sid** and Ubuntu **jammy,
noble, questing, resolute, stonking**. Architectures: **amd64, arm64 and
i386** (upstream's x86_64, arm64 and i386 builds). Other architectures are
not built.

## How it is built

- **Upstream's release binaries, repackaged.** One `.deb` per architecture
  for every suite, versioned `<version>-<build>~griffo`, from upstream's
  `scc_Linux_<arch>.tar.gz`. They are static Go binaries, so the package
  has no dependencies.
- **Completions**: upstream ships no completion files and no man page, so
  the bash, fish and zsh completions are generated at build time with
  `scc completion <shell>`.
- **`Conflicts: sc-controller`**: Debian forky/sid and Ubuntu 26.10 ship
  sc-controller (a Steam Controller driver), which also installs
  `/usr/bin/scc`. apt will offer to remove it rather than fail on the
  file clash.
- **Tested before release**: each package is installed on jammy, bookworm,
  resolute and sid (arm64 under QEMU) and counts a sample tree, checking
  the JSON totals.

## Install / Update

### The Debian way (apt)

```sh
sudo install -d -m 0755 /etc/apt/keyrings
sudo curl -fsSL https://deb.gaofn.xyz/deb.gaofn.xyz.gpg -o /etc/apt/keyrings/deb.gaofn.xyz.gpg
sudo curl -fsSL https://deb.gaofn.xyz/deb.gaofn.xyz.sources -o /etc/apt/sources.list.d/deb.gaofn.xyz.sources
# Debian 12 (bookworm): fetch deb.gaofn.xyz-bookworm.sources instead
sudo apt update
sudo apt install scc
```

### Manual installation

1. Download the `.deb` for your architecture from the
   [Releases](https://github.com/gaofengnan/scc-debian/releases) page.
2. Install it:

```sh
sudo apt install ./scc_*.deb
```

## Building locally

Requires Docker and `dpkg-dev`:

```sh
./build_debian.sh 4.1.0 1 all   # -> scc_4.1.0-1~griffo_{amd64,arm64,i386}.deb
./build_src.sh    4.1.0 1       # -> *.dsc / *.orig.tar.gz / *.debian.tar.xz
```

## How releases work

A scheduled workflow (`check-upstream.yml`) compares the latest scc release
with the latest release published here and, once upstream's three Linux
tarballs are attached, dispatches `release.yml`. That validates the upstream
licence (MIT), builds the three packages and the source package, smoke-tests
them and publishes a GitHub Release tagged `<version>+<build>`.

## Disclaimer

- This is an unofficial community packaging project, not affiliated with
  the scc project. For scc itself, see
  [boyter/scc](https://github.com/boyter/scc).
- This repo is not for scc bug reports, only for the Debian packaging.
- Inspired by the packaging approach of
  [neovim-debian](https://github.com/dariogriffo/neovim-debian).
