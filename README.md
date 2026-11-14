# Delta for Nix

Package the official Delta Linux binaries for `x86_64-linux` and `aarch64-linux`.
The current stable release is pinned in `sources.json` with a URL and SHA-256 hash for each architecture.
Delta is proprietary. See [Zed's terms](https://zed.dev/terms) and the [Delta Early Access Agreement](https://delta.dev/early-access).

## Usage

```sh
nix run . -- --version
nix build .#delta
nix run .#update
```

Run the update command from the repository root. It prints a version only when the pin changes.
It fetches and hashes both architectures before replacing `sources.json`.
To run from an uncommitted checkout whose files are still untracked, use `nix run path:.` or `nix build path:.#delta`.

Add the flake to a NixOS or Home Manager configuration:

```nix
inputs.delta = {
  url = "git+https://forge.asnk.io/sugar/delta.git";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Install `inputs.delta.packages.${pkgs.stdenv.hostPlatform.system}.delta`.
Alternatively, add `inputs.delta.overlays.default` to `nixpkgs.overlays` and install `pkgs.zed-delta`.
Overlay consumers must allow the unfree `delta` package in their Nixpkgs configuration.
The binary name conflicts with the `delta` Git diff pager; install only one on a given PATH.

Use the same Nixpkgs input as the host graphics stack. Older package glibc versions can fail to load newer host GPU drivers.
The package uses Nixpkgs libraries, preserves the Wayland/Vulkan/EGL runtime paths, and disables the built-in updater.
The desktop entry uses `delta open %U` to forward links through the CLI.

## Forgejo automation

- `update.yaml` checks the latest stable release every day at **03:00 Asia/Shanghai** (`0 19 * * *` UTC). It builds and checks a changed release, pushes a signed-off update of `sources.json` to `main`, then dispatches `cache.yaml`.
- `cache.yaml` runs on every push and supports manual dispatch. It evaluates both architectures, builds the native architecture on `nixos-latest`, checks both executables, and uploads the output closure to both caches.
- The workflows use the same runner and authentication conventions as [sugar/magpie](https://forge.asnk.io/sugar/magpie/src/branch/main/.forgejo/workflows).

Cache destinations:

- `https://cache.asnk.io`, uploaded through `https://amber.asnk.io` with Forgejo OIDC.
- `https://delta.cachix.org`, uploaded with the repository secret `CACHIX_AUTH_TOKEN`. The token must have write access to the `delta` cache.

Enable repository Actions and provide a `nixos-latest` runner with Nix and flakes enabled.
The automatic Forgejo token must allow pushing to `main` and dispatching workflows.
Amber must authorize this repository's Forgejo OIDC claims. Its issuer-specific configuration advertises audience `https://amber.asnk.io`.
Cachix credentials and the repository's Amber authorization are deployment settings; they are not stored in this repository.

Builds follow the runner's native architecture. Supporting both architectures in the package does not make a single native runner build both.

## Validation

```sh
nix flake check --all-systems --no-build
nix build .#delta
./result/bin/delta --version
./result/bin/delta-app --version
nix fmt
statix check
```

The build checks the GUI binary's version and validates the desktop entry.
Version checks do not establish GUI, GPU, input-method, or deep-link correctness.
