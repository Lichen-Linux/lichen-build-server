# Repository

This document will cover how to create a simple repository for LBS.

## Start

To start, create a folder with your repo's name.

`mkdir "mydistro-core"`

Inside that folder, create a git repository

`cd "mydistro-core" && git init`

## Structure

Each package relies on two files, `manifest.algae` and `package.ver`. These must be together in a folder matching the package's name. The easiest way to achieve this is to have folders 'A-Z' and '0-9' containing each package, for example, the package "MyPackage" would look like this:

```text
mydistro-core/
    |
     - M/
       |
        - MyPackage/
	      |
	       - manifest.algae
	       - package.ver
```

# Required files

## lichen.repo

LBS Repositories contain a `repository.lichen` file in the repo's root directory that contains some important information about it:

`REPO_ORG`: This is the Organization or Distribution name. Example "MyDistro"

`REPO_NAME`: This is the name of the repository. Example "Core"

`REPO_SUPPORTED_ARCH`: !!! Currently Unused !!! The architectures this repository can be built for as an array. Example `REPO_SUPPORTED_ARCH=("x86_64" "aarch64" "riscv")`

## package.config

This file contains the `assemble_package()` function that is required for LBS, and lists the modules needed for packaging in an array.

### Modules

Modules are small bash snippets that can be invoked in `assemble_package()` to perform certain actions. For example, a traditional package layout could look like:

```bash
modules=("assemble_core_package" "write_metadata")
assemble_package() {
    for module in modules; do
        source "$PKG_REPO_LOC/modules/${modules[module]}.module"
    done
}
```

With "mydistro-core/modules" containing `assemble_core_package.module` and `write_metadata.module`, each containing:

```bash
# assemble_core_package.module

tar -I 'zstd --ultra 22' -cf "${LICHEN_PKG_DIR}/${PKG_FULLNAME}.pkg" -C "$PKG_DEST_DIR" .
```

```bash
# write_metadata.module

local pkg_log_dir="${LICHEN_META_DIR}/${PKG_FULLNAME}.meta"

echo "PKG_NAME=$PKG_NAME" >> $pkg_log_dir
echo "PKG_PRETTY=$PKG_PRETTY" >> $pkg_log_dir
echo "PKG_DESC=$PKG_DESC" >> $pkg_log_dir
echo "PKG_VER=$LATEST_TAG" >> $pkg_log_dir
echo "PKG_CHKSUM=$(sha512sum ${PKG_WORK_DIR}/${PKG_FULLNAME}.lpkg | head -c 128)" >> $pkg_log_dir
```

The reason for the split between package.config and the modules is so that certain steps in the process can be skipped under certain conditions, or certain packages can be treated differently without having a single massive package.config file.

The next step in the process is to [Create your first package](PACKAGE.md)