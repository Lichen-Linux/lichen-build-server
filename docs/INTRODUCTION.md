# Introduction

> [!WARNING]
> Docs are still under construction, and are not fully complete as of yet.
> I am actively working on this.

**Lichen Build Server (LBS)** is a standalone, modular build orchestrator and packaging manager. The main focus of LBS is to provide the infrastructure of a build system without dictating how you want to build or package an application or library.

Although LBS is developed alongside the Lichen Linux distribution, it is completely isolated from it and is designed to not make choices for you.

## But... Why?

When I decided I wanted to try building a Linux distribution, I realized pretty quickly that the most tedious (and, frustratingly, the least developed for) part of the process is package building and, well, packaging. Lichen uses a unique packaging format and most build managers or tools either require their own in-depth knowledge of their systems, or only package for pre-existing types (deb, rpm etc). Lichen aims to make this far simpler by being written in plain bash, and relying on the *user* to define their own packaging formats and handle the bash responsible for it in the repo itself. I found that this approach makes the entire system far simpler, and as things go along I will keep updating LBS to be even better.

## How do I get started?

Whether you want to start from scratch with your own unique packaging format, or use a more traditional packaging style, the first step is to clone LBS.

`git clone https://github.com/Lichen-Linux/lichen-build-server.git`

Upon first launch, LBS will copy `config.lichen.default` to `~/.config/lichen-build/config.lichen`. There are a few options in here worth checking:

`LICHEN_REPO`: This is the location of your repository to build. This will be covered in REPOSITORY.md.

`LBS_PACKAGE_STORE`: This is the location of the build artifacts and finalized packages. By default, this is set to `$HOME`, however if you have a separate mount for bulk storage, you can change this.

`LICHEN_AUTO_UPDATE` and `LICHEN_AUTO_UPDATE_REPO`: These control how LBS handles updating itself and its repository. If commented out, it will prompt to update LBS when it detects a new release, and same for the repo. Setting this to `true` will automatically update when a new release is found, setting to `false` will skip all updates automatically.

The next step is to create a [Repository](REPOSITORY.md).