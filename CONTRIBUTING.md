# Contributing

This repository is the development environment of CODAL for the STeaMi board. The code of the board
lives in the repositories that `make setup` clones under `codal/` (see the README); each of them
takes its own pull requests.

## Getting started

```bash
git clone https://github.com/steamicc/codal-steami.git
cd codal-steami
make prepare   # git hooks; needs Node.js 20.17 or later
```

Then open `codal-steami.code-workspace` in VS Code and reopen it in the dev container, or build
from a terminal as the README shows.

The toolchain image has no Node.js: run `make prepare` and commit on your machine, not in the dev
container. Without the hooks, the same checks run on each pull request.

## Workflow

1. Open an issue.
2. Create a branch from `main`.
3. Open a pull request that references the issue (`Closes #N`).
4. The pull request is merged with a squash once the CI is green: its title becomes the commit
   message, so it follows the commit format too.

Never push to `main` directly.

## Branches

`<type>/<kebab-case>`, with `type` among `feat`, `fix`, `docs`, `tooling`, `ci`, `test`, `style`,
`chore` and `refactor`. Example: `fix/samples-address`.

## Commit messages

[Conventional Commits](https://www.conventionalcommits.org), in English, as in the STeaMi
libraries:

```text
<type>(<scope>): <Description with a capital letter and a final period.>
```

- Header of 78 characters at most; no emoji.
- Types: `build`, `chore`, `ci`, `docs`, `feat`, `fix`, `perf`, `refactor`, `revert`, `style`,
  `test`, `tooling`.
- Scope, optional: `makefile`, `devcontainer`, `workspace`, `ci`, `docs`, `deps`.
- No attribution line (`Co-Authored-By`, "Generated with").

Examples:

```text
fix(makefile): Clone the samples from the steamicc organisation.
ci: Pin the toolchain image by digest.
docs: Explain how to build one sample.
```

## Code style

- `Makefile`: tabs in recipes, comments in French as in the existing file.
- C and C++ sources of the CODAL repositories: `.clang-format` and `.clang-tidy` of this
  repository (Google base, 4 spaces, 120 columns). The dev container formats on save.
- Other files: `.editorconfig`.

## Checks

| Check | Where | What |
| --- | --- | --- |
| `build-target` | each pull request, `main` | job `lint`: workflows and toolchain image; job `build`: `make setup`, `make build_all`, then one more sample; job `ci-ok`: green when both are |
| `check-commits` | each pull request | branch name, commit messages |
| `pr-title` | each pull request | pull request title |

Before a pull request that changes the `Makefile`, run `make build_all` and build one sample
(`make build_codal-steami-samples SAMPLE=COMPOSANTS_SAMPLE`).

## Tool versions

Tools are pinned to an exact version, never to a range or to `latest`: the npm tooling in
`package.json`, the actions by commit in the workflows.

The toolchain image only has the tag `latest`, so it is pinned by digest, in three files that change
together: `.devcontainer/Dockerfile`, `.github/workflows/build-target.yml` and `README.md`.
`build-target` fails when they differ.
