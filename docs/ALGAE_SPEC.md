# Algae Spec

A `.algae` file is a shell-compatible script that contains core information about a package and how to assemble it. It is accompanied by a `package.ver` file that, when sourced, places the latest tagged release into the $LATEST_TAG variable.

The head of an algae manifest is metadata about the package. The variables are as follows:

`PKG_NAME="example"`: The name of the package (in lowercase, with `-` instead of spaces.)
`PKG_PRETTY="Example"`: The name of the package as shown to the user. This can contain spaces.
`PKG_DESC="An example package for Lichen"`: The description of the package as shown to the user.
`PKG_URL="https://github.com/example/example.git"`: The upstream repository or tarball of the package. This MUST be a link to a directory of tar files or a git repository.
`PKG_LICENSE="bsd-3-clause"`: The license of the upstream package.
`PKG_MAINTAINER="Me!"`: The maintainers' name.
`PKG_PROVIDES="example example2"`: Binaries that the package provides when built.

There are two upstream types, prepackaged and git. Every manifest must contain one flag denoting it's type.

`FLAG_GIT=1`: Upstream PKG_URL is a git repository
`FLAG_PREPACKAGED=1`: Upstream PKG_URL is a directory of .tar source releases.

`MAKE_DEPENDS="glibc acl attr libxcrypt"`: Everything the build system needs to build and use before building this package.
`DEPENDS="glibc acl attr libxcrypt"`: Everything the resulting binary needs installed on the target system in order to function.

`PKG_JOB_PRIORITY=2`: How many threads the build server should try to allocate to the compiler.

The body of an algae manifest is the build() function. This denotes how the package should actually be built. There are a set of variables that the system uses to package binaries correctly:

`PKG_THREADS`: Amount of threads allocated by the build server. Note: This may not equal PKG_JOB_PRIORITY as the build server has logic to shrink thread count for higher concurrency.
`PKG_DEST_DIR`: This is what actually gets compressed as the package. Everything that needs to be shipped must end up here.

Here is the manifest.algae for Bash as an example:

```bash
PKG_NAME="bash"
PKG_PRETTY="Bash"
PKG_DESC="GNU Bourne Again SHell"
PKG_URL="https://ftp.gnu.org/gnu/bash/bash-${LATEST_TAG}.tar.gz"
PKG_LICENSE="gpl-v3+"
PKG_MAINTAINER="so4neet"
PKG_PROVIDES="bash bashbug"

FLAG_PREPACKAGED=1

MAKE_DEPENDS="glibc ncurses"
DEPENDS="ncurses"

PKG_JOB_PRIORITY=8

build() {

    _build_flags=(
        --prefix="/usr"
	--without-bash-malloc
    )

    ./configure "${_build_flags[@]}"
    make -j$PKG_THREADS
    make install DESTDIR="$PKG_DEST_DIR"
}
```