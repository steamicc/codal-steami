# codal-steami

[![build-target](https://github.com/steamicc/codal-steami/actions/workflows/build-target.yml/badge.svg)](https://github.com/steamicc/codal-steami/actions/workflows/build-target.yml)

Development environment for [CODAL](https://github.com/lancaster-university/codal) on the
[STeaMi](https://www.steami.cc/) board: one `Makefile`, one Docker image and one VS Code workspace
to clone, build, flash and debug the CODAL repositories of the board together.

CODAL (Component Oriented Device Abstraction Layer) is the C++ runtime developed by Lancaster
University, used as the support library of Microsoft MakeCode.

The CODAL support of the board is being resumed (December 2026). The maintained ways to program the
board are MicroPython and Arduino: see the [STeaMi wiki](https://wiki.steami.cc).

This repository is a fork of [codal-letssteam](https://github.com/letssteam/codal-letssteam), which
builds several STM32 boards. This one only keeps the STeaMi.

## Repositories

`make setup` clones these repositories under `codal/`:

| Repository | Role | Cloned in |
| --- | --- | --- |
| [letssteam/codal](https://github.com/letssteam/codal) | Build system | `codal/` |
| [letssteam/codal-core](https://github.com/letssteam/codal-core) | CODAL runtime | `codal/libraries/codal-core` |
| [letssteam/codal-stm32](https://github.com/letssteam/codal-stm32) | STM32 drivers and board variant | `codal/libraries/codal-stm32` |
| [letssteam/codal-jacdac](https://github.com/letssteam/codal-jacdac) | Jacdac, used by the samples | `codal/libraries/codal-jacdac` |
| [steamicc/codal-stm32-STEAM32_WB55RG](https://github.com/steamicc/codal-stm32-STEAM32_WB55RG) | Target of the board: model, default application (Blink), debug scripts | `codal/libraries/codal-stm32-STEAM32_WB55RG` |
| [steamicc/codal-steami-samples](https://github.com/steamicc/codal-steami-samples) | Samples, built as a target on top of the board target | `codal/libraries/codal-steami-samples` |

The layers shared with other boards stay in the `letssteam` organisation; what is specific to the
STeaMi is in `steamicc`.

## Prerequisites

- Docker.
- VS Code with the Dev Containers extension, to work in the editor.

The image [`letssteam/makecode-toolchain`](https://hub.docker.com/r/letssteam/makecode-toolchain)
holds the compiler and the tools; nothing else is installed on the machine.

## Usage

### In VS Code

1. Clone the repository:

   ```bash
   git clone https://github.com/steamicc/codal-steami.git
   cd codal-steami
   ```

2. Open `codal-steami.code-workspace` and choose "Open Workspace".
3. Choose "Reopen in Container". The first start clones the repositories and builds the Blink.
4. Use the build tasks of the workspace: they call the targets of the `Makefile`.

### From a terminal

Without VS Code, run `make` in the image:

```bash
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD":/work -w /work \
    letssteam/makecode-toolchain:latest@sha256:957c27d3d589234f31a24e7ecb4dd5dc336055413b0161c751c3fbfeeef5f909 make setup build
```

## Make targets

| Command | Effect |
| --- | --- |
| `make setup` | Clone the repositories that are missing. |
| `make build` | Build the current target and sample (the Blink of the board target the first time). |
| `make build_codal-stm32-STEAM32_WB55RG` | Build the default application of the board target (Blink). |
| `make build_codal-steami-samples SAMPLE=LEDS_BOUTONS_SAMPLE` | Build one sample. Without `SAMPLE`, the default sample. |
| `make build_all` | Build both targets. |
| `make pull_all` | Update every repository (`git pull --ff-only origin main`). |
| `make tag_codal-stm32-STEAM32_WB55RG VERSION=v1.2.0` | Prepare a version of a target: a branch with a new `target-locked.json`, to commit and open as a pull request. Same for `tag_codal-steami-samples`. |
| `make flash` | Build, then flash through the debug probe with pyOCD. |
| `make flash_openocd` | Build, then flash with OpenOCD. |
| `make clean` | Remove the build folder and the copied files. |
| `make deepclean` | Remove `codal/`, after checking that no repository has uncommitted changes, untracked files, unpushed commits or stashes. |
| `make list` | List every target. |

The names of the samples are the flags tested in
[`samples/main.cpp`](https://github.com/steamicc/codal-steami-samples/blob/main/samples/main.cpp)
of the samples repository.

The build writes `codal/STM32.hex` and `codal/STM32.bin`. Without a debug probe, copy one of them
to the `STeaMi` USB volume to flash the board.

A build with another target or another sample starts from an empty build folder: the libraries
are not rebuilt otherwise, and objects of the previous build would be linked.

## Debugging

The workspace has two Cortex-Debug configurations, "Debug (OpenOCD)" and "Debug (PyOCD)". They use
the files of `scripts/` in the board target (`openocd.cfg`, `STM32.svd`), which the `Makefile`
copies to `codal/scripts`.

## Contributing

Open an issue before a pull request. [CONTRIBUTING.md](CONTRIBUTING.md) gives the branch and
commit conventions, the checks and the code style.

## License

[GPL-3.0-or-later](LICENSE), with an [additional permission](LICENSE-EXCEPTION.md) to link with the
software of STMicroelectronics under SLA0044 (Bluetooth and USB).

The code published before this change was under the MIT license: its notice stays in [LICENSES/MIT.txt](LICENSES/MIT.txt).
