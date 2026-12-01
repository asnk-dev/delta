# Agent Rules

This repository packages the official Delta Linux binaries for Nix and maintains
GitHub Actions workflows for release updates and binary-cache uploads.

Adapted from [Nexus Agent Rules](https://github.com/ignisnet/nexus/blob/main/AGENTS.md).

## Parallel Work and Git Worktrees

- Give each sub-agent a concrete scope and exclusive file ownership. Keep
  dependent work sequential.
- When the user authorizes branches and worktrees, give each parallel writer a
  dedicated worktree after the shared baseline is committed and clean.
- Otherwise, assign disjoint paths in the primary worktree or use read-only
  workers. Only one writer may edit a given file.
- Workers leave staging, commits, merges, and pushes to the lead agent.
- The lead reconciles worker changes before presenting the final result.
- Preserve unrelated user changes. Include the branch, worktree, files, and
  completed checks in each handoff.

## Comments and Documents

- Keep comments only for a constraint, reason, or contract. Prefer one line.
- Describe the current behavior. Keep conversation history and debugging notes
  out of code comments, commit bodies, and project documents.
- Omit comments that repeat the code, option name, or workflow step.
- Write documentation, comments, commit messages, and workflow messages in English.
- Keep documents focused on the information needed to use or operate the package.

## Packaging and Validation

- Keep release URLs and hashes in `sources.json`. Use `update.sh` to refresh both
  architectures together; replace the manifest only after both downloads succeed.
- Keep direct ELF dependencies in `buildInputs`. Preserve runtime search paths
  needed by Wayland, Vulkan, EGL, and host graphics drivers.
- Keep the desktop entry routed through the CLI and the built-in updater disabled.
- Use the host's Nixpkgs input when integrating the package with its graphics stack.
- Format changed Nix files with `nixfmt`. Run `statix check`, parse changed Nix
  files with `nix-instantiate --parse`, and run `git diff --check` before committing.
- For packaging changes, evaluate both supported systems, build the native
  package, and run both executables. Report GUI and other-architecture checks
  separately from version checks.
- For updater changes, check the update and no-change paths with a temporary
  manifest. For workflow changes, validate YAML and embedded shell commands.
- Read `README.md` for package commands and GitHub Actions deployment requirements.

## Secrets and Cache Uploads

- Supply credentials through environment variables or GitHub Actions secrets.
  Keep secret values out of files, logs, and commits.
- Keep public release and cache endpoints in configuration; they are not secrets.
- Preserve OIDC authentication for Amber and the Cachix token reference in CI.
- Cache changes must preserve uploads of existing store outputs as well as newly
  built outputs.

## Human Review and Git Authorization

- Present changed behavior, completed checks, risks, and unresolved items for
  human review before delivery.
- Stage, commit, push, create branches or worktrees, or rewrite history only when
  the user explicitly requests or approves those operations.
- Honor authorization already given in the conversation. Implementation alone
  does not authorize Git publication.
- Preserve files the user already staged and keep publication within the
  authorized scope.
- Obtain explicit approval for destructive operations or changes to shared
  credentials and infrastructure outside the requested scope.

Authorized commits follow `type(scope): subject`.

- Use `git commit -s` to include the `Signed-off-by:` trailer.
- Use an English, lowercase imperative subject with no trailing period and a
  scope that names the changed area.
- Do not add a `Co-authored-by:` trailer.
