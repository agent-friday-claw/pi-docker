# pi-docker: agent notes

Docker images for the Pi coding agent, published to GHCR as `ghcr.io/agent-friday-claw/pi-docker`. The user-facing docs are in `README.md`; the testing checklist is in `docs/TESTING.md`.

## Layout

```
pi                                  launcher: docker run wrapper (--flavour / PI_FLAVOUR, PI_PREVIEW_PORT); resolves its symlink to find .env
install.sh                          one-line installer (babbleon.ai/worker/install redirects to its raw URL; the old /agent/install still works): clone/update to ~/.pi-docker, exec ./setup with /dev/tty
setup                            one-time user setup: .env keys prompt, symlink ~/.local/bin/pi, PATH block in shell rc, pull; --uninstall
images/base/Dockerfile              minimal image  -> tags latest, minimal, minimal-<sha>, <sha>
images/base/pi-wrapper              /opt/pi-flavour/bin/pi (shadows the real pi on PATH; sets up the GitHub identities at startup)
images/base/git-identity            /opt/pi-flavour/bin: show/pin the GitHub identity per repo (user|agent|auto|list|token)
images/base/git-credential-pi       /opt/pi-flavour/bin: git credential helper "pi", token for the requested username
images/base/git-identities          /opt/pi-flavour/lib: shared shell helpers for the above
images/base/prompts/*.md            appended to the system prompt (environment.md, browser-canvas.md, github.md)
images/scratch/Dockerfile           FROM minimal-<sha>  -> tags scratch, scratch-<sha>
images/scratch/scratch-preview      serves .sb3 files on :3000 with TurboWarp links
images/scratch/pi-flavour/          copied to /opt/pi-flavour (extension that registers the scratch MCP server)
.github/workflows/ci.yml            job "minimal", then job "scratch" (build arg BASE_IMAGE=...:minimal-<sha>)
```

`<sha>` in tags is the full commit SHA (`github.sha`).

## Design decisions (agreed with the user)

- **Flavour images:** one image name, a tag per flavour. `latest` is the minimal image. Domain images build `FROM` the minimal image of the same commit. To add one, create `images/<name>/`, put its Pi config in `/opt/pi-flavour/`, add a CI job, and add a case to the `pi` launcher.
- **Each image provides its own config. The launcher must not write to `~/.pi`.** Pi has no system-wide config directory, so the wrapper passes `-e` for each `/opt/pi-flavour/extensions/*`, `--skill` for each `skills/*`, and `--append-system-prompt` for each `prompts/*.md`. MCP servers are registered by extensions via `pi.registerMcpServer` (tested, works). The wrapper skips subcommands (`mcp`, `install`, `auth`, ...), because `pi -e x mcp list` treats the words as a prompt. As a result, `pi mcp list` doesn't show image servers; use `/mcp` in a session.
- **Setup UX:** `bash -c "$(curl -fsSL https://babbleon.ai/worker/install)"` (guide page at babbleon.ai/worker, source in RoryFriday/babbleon-site `src/pages/worker.astro` + `src/content/worker.ts`; the page calls it "the Babbleon Worker", a general-purpose agent, with a small "Built on Pi" credit; the repo keeps the pi-docker name), or clone + `./setup`; then `pi` anywhere. setup is idempotent, writes only inside a marked `# >>> pi-docker >>>` block in the rc file, and refuses to overwrite a non-symlink `~/.local/bin/pi`. Writing the rc file is setup's job (opt-in by running it); the launcher itself still never writes to `~/.pi`. Tested in a sandbox (fake HOME, stub docker, pty), not yet on macOS.
- **Port 3000 is published in every flavour** and serves as the agent's "browser canvas" for previews, tools and UIs. The launcher sets `PI_HOST_URL=http://localhost:$PI_PREVIEW_PORT` (default 3000).
- **Slim base:** installs use `--no-install-recommends`. There is no build-essential (the agent is told to `apt-get install` it on demand) and no pip (Debian blocks system-wide pip; uv is in the base image instead). Included: bash, git, curl, jq, unzip, less, vim, openssh-client, procps, python3, node 22, uv.
- Sizes (amd64, compressed): minimal 225 MB, scratch 378 MB (were 327 / 498 before slimming).

## Git and GitHub

- Commit as **Agent Friday <ai.agent.friday.001@gmail.com>** for that commit only: `git -c user.name="Agent Friday" -c user.email="ai.agent.friday.001@gmail.com" commit ...`. Don't change the repo config, which is the user's (rfriday).
- Push with the `GH_AGENT_TOKEN` env var, without storing it anywhere:
  `git -c credential.helper= -c credential.helper='!f() { echo username=agent-friday-claw; echo "password=$GH_AGENT_TOKEN"; }; f' push origin main`
  The token is fine-grained (Contents and Workflows read/write, all repos).
- Every push to `main` rebuilds both images (about 5 min with a warm cache; a cold scratch build takes about 40 min because of goboscript on arm64). Check a run with `curl -H "Authorization: Bearer $GH_AGENT_TOKEN" https://api.github.com/repos/agent-friday-claw/pi-docker/actions/runs?per_page=1`.
- The user sometimes edits files directly on GitHub. Fetch before pushing, and rebase if behind.
- Docker isn't available inside the agent container, so images can only be verified through CI and the GHCR registry API.

## Current status

- Done and published (CI green): flavour split, image-provided config, port 3000 canvas, slimmed base.
- **Verified at runtime:** `--append-system-prompt <file>` loads the file contents (the prompt notes show up in the agent's system prompt). The scratch extension and the rest of `docs/TESTING.md` have not been run yet.
- **GitHub access, two identities (user's choice):** *user* = `GH_TOKEN`/`GH_USERNAME` (commits as the user, in their repos), *agent* = `GH_AGENT_TOKEN`/`GH_AGENT_USERNAME` (commits as the agent, in its own repos). Either or both are optional; `GH_DEFAULT_IDENTITY` (agent|user, default agent) applies to repos under neither account. Per repo, a pin (`git-identity user|agent`, stored in `.git/config`) beats the remote owner, which beats the default. Mechanism: at startup the wrapper calls `/user` for each token (in parallel, 3 s timeout) and writes `~/.config/pi-git/{user,agent}.gitconfig` (user.name, noreply email, `credential.https://github.com.username`), plus `identities.gitconfig`. That file includes the default identity, then `includeIf "hasconfig:remote.*.url:https://github.com/<login>/**"` for each account, and is included from the global config. The system credential helper `pi` maps the requested username to its token. `setup` asks for both identities and the default. `prompts/github.md` tells the agent to ask before creating repos or pushing and to name the identity. `gh` is not installed (slim); if installed, it reads `GH_TOKEN` (the user's account). Tested locally with both real accounts; not yet in the built image.
- The user's `~/.pi/agent/mcp.json` no longer has the old `scratch` entry.
- Possible follow-ups (not requested yet): a `:dev` flavour with build-essential and other heavy tools; short-SHA tags; `paths-ignore` for docs-only pushes in CI.
