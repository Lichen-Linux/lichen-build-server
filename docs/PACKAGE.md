# Creating a package

Creating a package is simple, create a folder with the name of the package, and inside it create `manifest.algae` and `package.ver`

## manifest.algae

This file is the true "package" file. This contains the metadata about the application or library and how to build it.

Each manifest follows the [Algae](ALGAE_SPEC.md) spec, and contains a `build()` function, here's an example:

```bash
PKG_NAME="bash"
PKG_PRETTY="Bash"
PKG_DESC="GNU Bourne Again SHell"
PKG_URL="https://ftp.gnu.org/gnu/bash/bash-${LATEST_TAG}.tar.gz"
PKG_LICENSE="gpl-v3+"
PKG_MAINTAINER="Me!"
PKG_PROVIDES="bash bashbug"

FLAG_PREPACKAGED=1

MAKE_DEPENDS="glibc ncurses"
DEPENDS="ncurses"

PKG_JOB_PRIORITY=8

build() {
    _build_flags=(
        --prefix=/usr
	--without-bash-malloc
    )

    ./configure "${_build_flags[@]}"
    make -j$PKG_THREADS
    make install DESTDIR="$PKG_DEST_DIR"
    ln -s bash "$PKG_DEST_DIR/usr/bin/sh"
}
```

The variable `PKG_JOB_PRIORITY` sets the ideal number of threads the package should be built with.

## package.ver

This is a small file that places the latest version number in `LATEST_TAG`. Example:

```bash
LATEST_TAG=$(curl -s "https://ftp.gnu.org/gnu/bash/" | grep -oP 'bash-[0-9]+\.[0-9]+(\.[0-9]+)?\.tar\.gz' | sed 's/bash-//;s/\.tar\.gz//' | sort -V | tail -n 1)
```

