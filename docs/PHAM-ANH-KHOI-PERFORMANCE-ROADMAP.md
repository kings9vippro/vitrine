# Phạm Anh Khôi — Vitrine performance and design implementation prompt

> Status: engineering specification and safe implementation plan. This document does not claim that Rust is already linked into the tweak or that playback has been accelerated. Every implementation must be measured and built before being described as complete.

## Mission

Evolve `kings9vippro/vitrine` into a polished, responsive Spotify iOS customization with a coherent Liquid Glass design system, carefully optimized native code, useful user-facing configuration, typography choices, and a richer alternate app-icon collection. Preserve the upstream project and every existing feature unless a change is explicitly required and independently verified.

Developer credit shown in the product: **Phạm Anh Khôi**.

## Non-negotiable constraints

1. Audit the current source and build graph before editing. Do not replace whole files based on assumptions or snippets.
2. Preserve Spotify compatibility, existing preferences, migrations, accessibility behavior, and feature toggles. Keep changes small, reversible, and isolated.
3. Do not claim a playback-performance improvement from language choice alone. Measure launch time, UI frame pacing, memory, CPU, battery, audio underruns, and scrolling before and after.
4. Never perform allocation, locks, logging, file/network I/O, Objective-C messaging, or Rust panic unwinding on a real-time audio render callback.
5. Keep Spotify's private playback engine and account/authentication flows intact. Do not reimplement login, bypass authentication, or change credential/keychain behavior as part of a visual/performance pass.
6. Keep C# out of the injected iOS runtime unless a concrete, supported .NET deployment requirement is demonstrated. Do not add a second runtime merely to satisfy a language checklist.
7. Build and test for the actual supported iOS device architectures. The current Theos target declares `ARCHS := arm64`; do not change it to `arm64e` blindly. arm64e pointer-authentication ABI and deployment compatibility must be validated against the toolchain, target OS, host app, and packaging process. Keep a working arm64 build.
8. Respect the repository's GPL-3.0 licensing and preserve attribution/notices for reused code and assets.

## Language and module boundaries

### Objective-C / Objective-C++

Keep UIKit integration, Logos hooks, Spotify runtime interaction, settings pages, lifecycle notifications, and Objective-C object ownership in the existing native layer. Use Objective-C++ (`.mm`) only where a real C++ or Rust bridge is needed. Avoid gratuitous rewrites of stable hooks.

### C++

Use C++ only for isolated, measurable native components where it offers a clear benefit or is required by an existing dependency. Keep interfaces narrow, avoid exceptions across C ABI boundaries, and do not duplicate UIKit or Spotify behavior.

### Rust

Rust is an optional implementation tool for pure, deterministic, CPU-bound work that is currently demonstrably expensive and can be separated from UIKit and Spotify runtime objects. Candidate areas must be found by profiling first: parsing/normalizing metadata, bounded batch transformations, cache indexing, or other off-main-thread data processing. Do not move audio rendering, playback state ownership, or real-time callbacks into Rust.

For any Rust module:
- expose a small `extern "C"` ABI with fixed-width integers, opaque handles, byte buffers plus explicit lengths, and documented ownership;
- catch panics inside every exported boundary (`catch_unwind`) and return stable error codes; never unwind into Objective-C/C++;
- validate pointers, lengths, integer overflow, UTF-8, and allocation limits;
- keep work off the main thread and audio render thread;
- make cancellation and lifetime rules explicit;
- compile a static library for the exact iOS target and link it only after the build pipeline can verify the artifact;
- add unit tests, C/Objective-C++ ABI smoke tests, and sanitizer/fuzz coverage where feasible;
- compare against the existing implementation and retain the native version when Rust is not faster or makes maintenance/size worse.

Do not add Rust dependencies without a concrete need. Prefer `no_std` only if the use case and platform integration genuinely benefit; do not use it as a marketing label.

### C# decision

C# is not a default part of this iOS tweak. A .NET/Mono runtime increases package size, startup work, memory use, and deployment complexity. Use C# only for a separately justified tooling or build-time utility that runs on the developer/CI host—not in the injected iOS process by default.

## Performance work

1. Establish reproducible baselines on a supported physical device and the same Spotify build.
2. Profile the actual hot paths before selecting code to port. Prioritize repeated work on the main thread, redundant image decoding, unbounded caches, repeated layout, expensive blur/material updates, and avoidable allocations.
3. Keep audio callbacks real-time safe. Precompute data on worker queues; publish immutable snapshots or use bounded lock-free handoff only when justified and reviewed.
4. Bound caches by cost/count, use correct invalidation, avoid retaining artwork or view trees indefinitely, and coalesce duplicate background work.
5. Avoid repeated Core Animation layer creation and redundant property writes. Reuse immutable objects and cache expensive derived values with explicit invalidation.
6. Keep animation responsive under Reduce Motion, Reduce Transparency, Increase Contrast, Dynamic Type, and low-power conditions.
7. Use Instruments (Time Profiler, Allocations, Leaks, Core Animation, Energy Log) and signpost critical operations. Record device, iOS, Spotify version, build flags, sample count, and test procedure.
8. Report measured deltas and confidence. If no reproducible improvement is found, do not merge a complexity-increasing rewrite.

## Design and settings

Build on the existing Redesign Kit and its tokens rather than creating a second design system. Keep the existing Native and Redesigned mode boundaries intact.

Add a carefully organized, searchable settings experience with:
- a clear appearance section: glass intensity/material, blur/transparency fallback, accent color, AMOLED option, contrast, and animation intensity;
- typography controls: system default plus a small curated set of bundled/licensed fonts, adjustable size/weight where safe, preview rows, and Dynamic Type support;
- player and now-playing controls: artwork presentation, compact/expanded layout, motion, and visual density—without altering Spotify playback semantics;
- performance controls only where they correspond to real features, with safe defaults and clear descriptions;
- reset, export/import, and migration behavior that preserves unrelated Spotify settings and existing Vitrine preferences.

Every setting must have a stable namespaced key, default, migration behavior, accessibility label, localization entry, and a test. Avoid exposing experimental toggles that are not implemented.

## Fonts and assets

- Bundle only redistributable fonts with verified licenses; include license files and attribution.
- Register fonts using the supported iOS/CoreText mechanism and verify that they render Vietnamese diacritics, Dynamic Type, bold text, and fallback glyphs.
- Keep a system-font option and do not force a custom font globally.
- Add app icons through the existing `icons/` and `scripts/add-icons.sh` pipeline. Icons must be original or properly licensed, square 1024×1024, opaque, and visually distinct at small sizes.
- Verify each icon is included in Spotify's generated `Info.plist` and appears in the in-app icon picker. Do not overwrite the user's selected icon unexpectedly.

## ARM64 / arm64e and build system

- Preserve the current Theos target and first make a clean, repeatable arm64 build.
- Inspect compiler, linker, SDK, minimum iOS version, Logos output, vendor static libraries, and all transitive dependencies before enabling another architecture.
- If arm64e is supported by the exact toolchain and packaging target, add it as a separately tested architecture; verify pointer authentication and every linked object. Do not assume an arm64 binary is arm64e-compatible or vice versa.
- Ensure Rust target triples and C++ standard-library settings match the selected iOS target.
- Add CI checks for source validation, Rust tests, ABI smoke tests, and package inspection. Keep optional features opt-in and test the default release path independently.

## Validation and release gates

A change is ready only when:
- source checks and harnesses pass;
- clean default IPA build succeeds;
- optional feature combinations used by CI are tested;
- package contents, architectures, install name, dependencies, and minimum OS are inspected;
- no regression appears in login, playback controls, queue, lyrics, downloads, settings import/export, or app launch;
- settings survive relaunch and upgrades;
- font and icon assets are present and selectable;
- performance claims include before/after measurements;
- the exact workflow run and artifact are linked in the PR summary.

## Required implementation sequence

1. Inventory current modules, existing Swift/C/C++/Rust code, build scripts, and current CI failures.
2. Fix the existing default build failure before introducing new compiler/toolchain variables.
3. Profile playback-adjacent UI and background tasks without touching the audio render path.
4. Select at most one isolated candidate for a Rust prototype; benchmark it against the existing implementation.
5. Add the smallest safe FFI bridge only if the benchmark justifies it.
6. Improve settings and typography using existing page/row APIs and localization conventions.
7. Add original icon assets and verify the existing icon packaging pipeline.
8. Run all checks, build the IPA, inspect the package, and document limitations.

## Definition of done

The app remains a native iOS tweak with existing behavior intact; the visual system is coherent; settings, fonts, and icons are real and testable; any Rust/C++ module is justified by profiling and safely integrated; architecture support is proven by the build; and no unmeasured performance or compatibility claims are made.

**Developer credit:** Phạm Anh Khôi
