# Lichen Build Server

A modular, extensible, and concurrent build system for binary-release package managers. 

## Usage

LBS is built to be a blank slate without having to handle the boilerplate yourself. Being as such, you start with the build server itself which can orchestrate and build packages, then bundle them based off of your own logic contained in your repo.

Add your repository's path into the central config file, `~/.config/lichen-build/config.lichen`, then run `./LBS lock` to lock the package versions, then `./LBS <arch>` to run the build.

## Documentation

Documentation on the build system and repository structure can be found in the /docs folder.
