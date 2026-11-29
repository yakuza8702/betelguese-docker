# betelguese-docker

Public container build for [Betelgeuse](https://github.com/Betelgeuse-AI/Betelgeuse), the native
RTX 3060 / SM86 runtime for Inkling 2 Mini.

The image is built from Betelgeuse's official prebuilt Linux x86-64 SM86 archive. It does not
compile Betelgeuse from source. The workflow runs only when manually triggered and resolves the
latest upstream release each time.

## Image

```text
ghcr.io/yakuza8702/betelguese-docker:latest
ghcr.io/yakuza8702/betelguese-docker:<upstream-tag>
```

Example upstream tag: `v0.8.0`.

## Build

GitHub Actions → **Build Betelgeuse image** → **Run workflow**.

On every run the workflow:

1. queries the latest release of `Betelgeuse-AI/Betelgeuse`;
2. selects the `betelgeuse-*-linux-x86_64-sm86.tar.gz` asset;
3. downloads it and records its SHA-256;
4. builds the Docker image from the archive;
5. pushes `latest` and the exact upstream release tag to GHCR.

The workflow is manual-only (`workflow_dispatch`); pushes do not build automatically.

## Run

```sh
cp .env.example .env
# edit AI_MODELS_PATH to the host directory that contains your models

docker compose pull
docker compose run --rm betelgeuse pull inkling-2-mini
docker compose up -d
docker compose logs -f
```

The model is stored under:

```text
${AI_MODELS_PATH}/betelgeuse/models/inkling-2-mini
```

The web UI and API are exposed on port `8092`.

If you use an existing external Docker `proxy` network:

```sh
docker compose -f compose.yaml -f compose.proxy.yaml up -d
```

## Context

The validated default is 16,896 tokens. `--context 32768`, `65536`, and `131072` are experimental;
test one at a time and watch `nvidia-smi` and `docker stats`. Larger contexts are not v0.8.0
release-validated.

## Known issue: tool-calling requests

Plain chat works, but requests containing a `tools` array currently fail with:

```text
400 Unable to generate parser for this template.
Automatic parser generation failed: NotImplemented: tojson sort_keys=true not implemented
```

This is an upstream Inkling chat-template/parser incompatibility, not a Docker build problem. The
template calls `tojson(sort_keys=true)`, which the server's automatic parser generator does not
implement.

The template can be patched to remove the 400, but that only exposes a second limitation in the
direct checkpoint engine:

```text
501 direct checkpoint mode supports temperature, top-k, top-p, and min-p sampling
```

`tool_choice: "none"` works, but `auto`/`required` invoke the grammar/structured-sampling path that
the direct engine does not support. As a result, structured agentic tool calls do **not** work with
the v0.8 Betelgeuse direct engine, even after patching the template.

Use Betelgeuse for plain chat. Use a runtime/model that supports tool-call grammars for agentic
workloads, or wait for upstream direct-engine support.

## Secrets and local data

- `.env`, `dist/`, model files, archives, checksums, and logs are gitignored.
- No Hugging Face token is needed; the model repository is public.
- The workflow uses the ephemeral `GITHUB_TOKEN` only for GHCR login.
- The repository contains no model weights and no credentials.

## GHCR visibility

After the first successful build, make the container package public in GitHub if you want
unauthenticated pulls:

GitHub → your profile → **Packages** → `betelguese-docker` → **Package settings** → **Change
visibility** → **Public**.

## Sources

- Betelgeuse: https://github.com/Betelgeuse-AI/Betelgeuse
- v0.8.0 release: https://github.com/Betelgeuse-AI/Betelgeuse/releases/tag/v0.8.0
