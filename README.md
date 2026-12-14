# Snow Leopard Engine

The engine inside [MetalHorizon](https://github.com/alexandreunitypro/MetalHorizon-FH6-Mac-Launcher): it runs Forza Horizon on Apple silicon Macs. Free to use.

**[⬇ Download the engine](../../releases/latest)** · [Credits](#credits) · [Source files](#source-files)

---

# Credits

**This engine stands on the work of these people and projects. Without them it would not exist. Thank you.**

| | By | What it brings | Licence |
|---|---|---|---|
| **[Highball](https://github.com/gauthierpiarrette/highball-engine)** | **Gauthier Piarrette** and contributors | The native Apple silicon route this engine follows: 35 patches to Wine, 34 to FEX, 14 to vkd3d-proton and DXVK, 8 to KosmicKrisp, the host libraries, and the signed Wine loader | LGPL-2.1-or-later for Wine, each component's own for the rest |
| **[Wine](https://www.winehq.org)** | **The Wine project** and its contributors | Windows' side of everything | LGPL-2.1-or-later |
| **[CodeWeavers](https://www.codeweavers.com)** | **CodeWeavers** | A large part of Wine's development, and CrossOver's published sources, from which the D3DMetal window support and msync come | LGPL-2.1-or-later |
| **D3DMetal and MetalFX** | **Apple** | Direct3D 12 on Metal. A separate download, as Apple made it, under Apple's own licence | Apple's |
| **[FEX](https://fex-emu.com)** | **The FEX-Emu team** | Runs the game's Intel code on Apple silicon | MIT |
| **[vkd3d-proton](https://github.com/HansKristian-Work/vkd3d-proton)**, dxil-spirv | **Hans-Kristian Arntzen** and contributors | Direct3D 12 on Vulkan | LGPL-2.1, MIT |
| **[DXVK](https://github.com/doitsujin/dxvk)**, dxbc-spirv | **Philip Rebohle** and contributors | Direct3D 11 on Vulkan | zlib, MIT |
| **[Mesa](https://www.mesa3d.org)**, KosmicKrisp | **LunarG**, **Google** and the Mesa project | Vulkan on Metal | MIT |
| **[steamac](https://github.com/fxgl/steamac)** | **FX GAMES FZ LLC**, Willie Abrams, Junmin Lee, Brian Misiak, Matthew Periut and others | 49 patches to KosmicKrisp | Apache-2.0, MIT for the Mesa patches |
| **[xodus](https://github.com/xodus-gaming)** | **The xodus project**, **Olivia Ryan** | The Xbox Gaming Runtime on Wine, Xbox packages and sign-in | LGPL-2.1 for the runtime, GPL-3.0 for xodus |
| **[Ferestre](https://github.com/icex/ferestre)** | **icex** | The Xbox edition of Forza on Wine | MIT |
| **[msync](https://github.com/marzent/wine-msync)** | **Marc-Aurel Zent**, after **Zebediah Figura**'s esync | Fast synchronization on macOS | LGPL-2.1-or-later |

### The people behind single fixes

- **[prsloan](https://github.com/prsloan)** wrote the fix that lets Forza Horizon 6 join online races ([highball-engine #40](https://github.com/gauthierpiarrette/highball-engine/pull/40)). It is used here as written.
- **[Inesh Dey](https://github.com/ineshd)** tracked down the Metal bug behind the black buildings ([highball-engine #35](https://github.com/gauthierpiarrette/highball-engine/pull/35)), and wrote one of the FEX patches.
- **Tarik Caramanico** wrote another of the FEX patches.
- **[Mathias Kowoll](https://github.com/MathiasKowoll/MacGameFix)** (MacGameFix) found the Rosetta freeze that the earlier Blackwell engines worked around.

### The libraries inside

GStreamer, FFmpeg, GnuTLS, GMP, Nettle, libtasn1, libidn2, libunistring, gettext, p11-kit, FreeType, libpng, Brotli, SDL, SPIRV-Tools, the Khronos Vulkan loader, Wine Mono and Wine Gecko. Their licences are in the `licenses` folder of every release.

MetalHorizon brings all of this together and adds its own patches, signed as such in the files.

**Someone is missing?** [Tell me](../../issues) and the name goes in.

---

# Source files

The patches to Wine and vkd3d-proton from an earlier release of the engine, each with its author at the top, and the scripts that build them.

| Folder | What is in it |
|---|---|
| [`wine/patches`](wine/patches) | The patches to Wine, applied in the order of their names. `hb-` are Highball's |
| [`vkd3d-proton`](vkd3d-proton) | The patches to vkd3d-proton and its shader compiler, Highball's and MetalHorizon's |
| [`build`](build) | The build scripts, and where the original sources come from |

**The complete source of every release is beside its download**, as `snow-leopard-engine-<version>-source.tar.xz`, on the [releases page](../../releases). It holds Wine and vkd3d-proton as built, every patch, and the build scripts.

Wine and its patches are under the LGPL-2.1-or-later ([text](wine/COPYING.LIB)), vkd3d-proton and its patches under the LGPL-2.1 ([text](vkd3d-proton/COPYING)). MetalHorizon's own changes to them are under the same licences. The engine's other components keep their own licences. See [LICENSE.txt](LICENSE.txt).
