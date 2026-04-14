# TFC Directional River Water Flow - Research Findings

## What We Tried

We attempted to make the Eclipse Shader render TFC river water with directional flow (waves scrolling in the river's flow direction) by:

1. Mapping each of TFC's 16 flow directions (`tfc:fluid/river_water:flow=eee`, `flow=nnn`, etc.) to unique block IDs (506-522) in `block.properties`
2. Defining those IDs in `blocks.glsl` with an `IS_TFC_RIVER()` macro
3. Encoding the flow direction index into the MATERIALS channel in the vertex shader (values 1.001-1.016)
4. Decoding the direction in the fragment shader and using a lookup table of 16 unit vectors to scroll wave noise directionally

## What We Discovered

### Finding 1: Iris only renders fluids as water when assigned to block.8

**Test:** Assigned `tfc:fluid/river_water` to block.510 instead of block.8.
**Result:** River water lost ALL shader effects (no reflections, no waves, no transparency). Looked like vanilla unshaded water.

**Conclusion:** Iris routes fluids through the `gbuffers_water` shader program ONLY when they're mapped to block.8 (`BLOCK_WATER`). Any other block ID causes the fluid to bypass the water rendering pipeline entirely.

This means splitting one fluid type across multiple block IDs (one per direction) is impossible while maintaining water rendering.

### Finding 2: F3 "Targeted Fluid" vs block.properties naming

- F3 debug screen shows: `tfc:river_water` (under "Targeted Fluid")
- block.properties matches against: `tfc:fluid/river_water` (the block registry name)
- These are different identifiers. The fluid registry name and the block registry name for TFC water are not the same.

### Finding 3: Fluid blockstate property filtering is untestable

Because fluids must be block.8 to render as water, we cannot test whether `:flow=eee` property filtering works on fluids. Even if Iris could read the `flow` property, we can't assign different block IDs based on it since all results must map to block.8.

### Finding 4: TFC Flow system details (from source code)

TFC's `RiverWaterBlock` has a `flow` blockstate property (`Flow` enum) with 17 values:
- 16 directions at 22.5-degree intervals: `eee`, `nee`, `n_e`, `nne`, `nnn`, `nnw`, `n_w`, `nww`, `www`, `sww`, `s_w`, `ssw`, `sss`, `sse`, `s_e`, `see`
- 1 no-flow value: `___`
- Direction vectors computed as: `vec3(cos(ordinal * PI/8), 0, -sin(ordinal * PI/8))`

## What Works (PR 1)

Adding `tfc:fluid/river_water` to block.8 gives river water full shader treatment:
- Reflections, transparency, caustics, wave animation
- But waves are omnidirectional (same as still water) - no flow direction

## Architectural Options for Directional Flow

### Option A: Iris change (recommended)

**What:** Add support for reading fluid blockstate properties and passing them to shaders via `mc_Entity` or a new uniform.

**Why this is better:**
- Solves the problem for ALL mods with custom fluid properties, not just TFC
- No mod-side changes needed - any shader can read the data
- Iris already reads block properties for solid blocks - extending to fluids is a natural addition
- One PR to Iris benefits the entire shader modding community

**How it could work:**
- Iris already assigns `mc_Entity.x` from block.properties. If it also allowed fluids to be assigned to non-water block IDs while still routing them through `gbuffers_water`, the shader could receive different IDs per flow direction
- OR: Iris could pass fluid blockstate properties as additional varying data (e.g., `mc_Entity.y`, `mc_Entity.z`)

**Complexity:** Medium. Requires understanding Iris's block/fluid rendering pipeline.

**Repository:** https://github.com/IrisShaders/Iris

### Option B: TFC mod change

**What:** Encode the flow direction into vertex color alpha (or another channel) when rendering river water geometry.

**Why this is worse:**
- Only fixes it for TFC, not for other mods with directional fluids
- Requires TFC maintainers to accept a rendering change for shader compatibility
- Vertex color channels may already be used by TFC for other purposes
- Shader must be specifically coded to read TFC's encoding - not a generic solution

**How it could work:**
- In TFC's fluid renderer, encode `flow.ordinal() / 16.0` into vertex color alpha
- Shader reads `gl_Color.a` in the vertex shader to determine flow direction
- No block.properties changes needed

**Complexity:** Low-medium. Requires understanding TFC's fluid rendering code.

**Repository:** https://github.com/TerraFirmaCraft/TerraFirmaCraft (branch: 1.21.x)

### Recommendation

**Option A (Iris change) is the better architectural choice.** It's a platform-level fix that benefits everyone. A PR to Iris that allows fluids assigned to non-block.8 IDs to still render through `gbuffers_water` would:

1. Enable our directional river flow feature
2. Allow other shaders to support modded fluids with custom properties
3. Follow the existing pattern (block properties already work this way for solid blocks)

Option B is a reasonable fallback if the Iris maintainers reject the approach or if it takes too long.
