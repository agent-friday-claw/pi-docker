# pi-docker

Docker images for [Pi coding agent](https://github.com/badlogic/pi-mono/tree/main/packages/coding-agent) by [@badlogic](https://github.com/badlogic).

Built via GitHub Actions and published to GHCR as one image name with a tag per flavour:

| Flavour | Tags | Contents |
|---|---|---|
| minimal | `latest`, `minimal`, `minimal-<sha>`, `<sha>` | Pi, Node.js, Python + uv, git and core CLI tools |
| scratch | `scratch`, `scratch-<sha>` | minimal + Scratch tooling and the scratch MCP server |

## Quick start

Requires Docker (Docker Desktop on macOS, or Docker Engine on Linux) and git. There's a step-by-step guide at **[babbleon.ai/worker](https://babbleon.ai/worker)**. To install, paste this into a terminal:

```bash
bash -c "$(curl -fsSL https://babbleon.ai/worker/install)"
```

That downloads this repo to `~/.pi-docker` (or updates it, if it's already there) and runs `./setup`. `https://babbleon.ai/worker/install` redirects to [`install.sh`](install.sh) in this repo, so you can read it first. Set `PI_DOCKER_DIR` to keep the repo somewhere else.

<details><summary>Or install by hand</summary>

```bash
git clone https://github.com/agent-friday-claw/pi-docker.git
cd pi-docker
./setup
```
</details>

Then open a new terminal and, from any project folder:

```bash
cd ~/my-project
pi
```

Pi opens with `/pi-workspace` mapped to your current folder.

### What `./setup` does

1. Checks that Docker is installed and running.
2. Creates `.env` from `.env.example` and asks for your API keys (input is hidden; press Enter to skip any). You can skip them all and use `/login` inside Pi for a subscription instead.
3. Recommends connecting GitHub (see [GitHub access](#github-access)): your account, a separate agent account, or both. It explains why, links to the token page with the permissions to tick, checks each token works, fills in the username from it, and asks which identity is the default.
4. Makes `pi` executable and links it as `~/.local/bin/pi` (set `PI_BIN_DIR` to use another directory).
5. If that directory isn't on your `PATH`, adds it to your shell's startup file (`~/.zshrc`, `~/.bashrc`, `~/.bash_profile` on macOS, or a fish `conf.d` file), inside a marked `# >>> pi-docker >>>` block.
6. Pulls the minimal image so the first start is quick.

It's safe to re-run: keys that are already set are kept, and nothing is added twice. Re-run it to add another provider's key or a GitHub token. It warns if another `pi` (for example a native npm install of Pi) comes first on your `PATH`.

- **Update the launcher:** run the install command again, or `git pull` in the repo (`~/.pi-docker` if you used the installer). The link points into the repo, so there's nothing to reinstall. Images update automatically on each start.
- **Uninstall:** `./setup --uninstall` removes the link and the `PATH` block. It leaves `.env` and `~/.pi` alone.

---

## The `pi` script

The `pi` script is a convenience wrapper around `docker run`. It:

- Loads API keys from the `.env` file in the repo (it follows the `~/.local/bin/pi` link back to the repo)
- Mounts your **current working directory** as `/pi-workspace` inside the container
- Persists Pi's settings and session history to `~/.pi` on your host
- Publishes container port 3000 (the agent's browser canvas, see below)
- Selects the image flavour (`minimal` by default) and passes any other arguments to Pi

```bash
pi                          # minimal image (:latest)
pi --flavour scratch        # scratch image (:scratch)
PI_FLAVOUR=scratch pi -c    # same, via env var, continuing the last session
PI_PREVIEW_PORT=3001 pi     # map the canvas to host port 3001 (e.g. for a second Pi)
```

### Browser canvas (port 3000)

Every image tells the agent that container port 3000 is published to your machine. The agent can serve previews, charts, generated pages, small tools or UIs there, and you open them in your browser at `http://localhost:3000`. The agent gets the host URL from `PI_HOST_URL`, so its links stay correct when you change `PI_PREVIEW_PORT`. Only one server can use the port at a time.

### GitHub access

The container is deleted when Pi exits; only your project folder survives. Connecting GitHub lets the agent keep what you build together under version control: `git init`, commit, push, and create new repos. It's optional but recommended, and `./setup` offers it.

There are two identities. Set up either or both:

| Identity | `.env` | The agent... |
|---|---|---|
| **user** (your account) | `GH_TOKEN`, `GH_USERNAME` | commits and pushes as you, in your repos |
| **agent** (its own account) | `GH_AGENT_TOKEN`, `GH_AGENT_USERNAME` | commits as itself, in its own repos, which keeps its work and access apart from yours |

**Which one is used, per repo:**
1. A pin: `git-identity user` or `git-identity agent`, stored in the repo's `.git/config`.
2. Otherwise the remote's owner: `github.com/<you>/...` uses user, `github.com/<agent>/...` uses agent.
3. Otherwise `GH_DEFAULT_IDENTITY` (`agent` unless set to `user`).

You can also just tell the agent ("commit this as me", "put it in your account"), and it pins the repo. Run `git-identity` in a repo to see the identity in effect and why, or `git-identity list` for both.

- **Tokens:** create a [fine-grained token](https://github.com/settings/personal-access-tokens/new) while signed in to each account. Grant *Contents: Read and write*, plus *Administration: Read and write* if the agent should create repos (and optionally *Pull requests* and *Workflows*). Choose *All repositories* so it can push to repos it creates, or *Only select repositories* to limit it. Set an expiry date. The agent can read the tokens, so give them only the access you're comfortable with.
- **How it works:** a git credential helper (`git-credential-pi`) answers with the token for whichever account git asks for. At startup the wrapper looks up each account's name and noreply email (`<id>+<login>@users.noreply.github.com`), and writes per-account git config, chosen by remote URL with `includeIf hasconfig:remote.*.url`. The agent is told to ask before creating a repo or pushing, and to say which identity it will use.

---

## Manual `docker run`

If you'd rather run the container directly:

```bash
docker run -it --rm \
  -e ANTHROPIC_API_KEY=sk-ant-... \
  -v $(pwd):/pi-workspace \
  -v $HOME/.pi:/root/.pi \
  -p 3000:3000 \
  -w /pi-workspace \
  ghcr.io/agent-friday-claw/pi-docker:latest   # or :scratch
```

---

## Image details

- **Base:** `node:22-bookworm-slim`
- **Package:** `@earendil-works/pi-coding-agent` (latest at build time)
- **Tools (all images):** bash, git, curl, jq, unzip, less, vim, ssh, ps/pkill, Node.js 22 + npm, python3 (3.11), [uv](https://docs.astral.sh/uv/)
- **Git:** two GitHub identities (yours and the agent's; see [GitHub access](#github-access)) with the `git-identity` command, and trusts the mounted workspace (`safe.directory`)
- **Not included:** a C/C++ compiler. The agent is told it can `apt-get install build-essential` (or any other package) when it needs one. It runs as root, and the install lasts until the container exits.
- **Scratch tooling (`:scratch` only):** [scratch-mcp](https://github.com/uukelele/scratch-mcp) at `/opt/scratch-mcp`, `goboscript`, `sb2gs`, `scratch-preview`
- **Platforms:** `linux/amd64`, `linux/arm64`
- **Default command:** `pi`

Both images are rebuilt automatically on every push to `main`. The scratch image is built on the minimal image from the same commit (`minimal-<sha>`).

### Layout and image-provided config

```
images/base/      Dockerfile for the minimal image + the pi wrapper
images/scratch/   Dockerfile (FROM the minimal image), scratch-preview,
                  pi-flavour/ (Pi config this image provides)
```

Each image provides its own Pi config, so the `pi` script never writes to your `~/.pi`. In the image, `pi` is a small wrapper (`/opt/pi-flavour/bin/pi`) that loads every directory in `/opt/pi-flavour/extensions/` (with `-e`) and `/opt/pi-flavour/skills/` (with `--skill`), and appends every `/opt/pi-flavour/prompts/*.md` to the system prompt. The base image's prompts tell the agent what's installed and how to add more (`environment.md`), about port 3000 (`browser-canvas.md`), and how to use git and GitHub (`github.md`). The scratch image adds an extension to `/opt/pi-flavour/extensions/` that registers the `scratch` MCP server. To add a new flavour, create `images/<name>/` with a Dockerfile `FROM` the minimal image, copy its config into `/opt/pi-flavour/`, and add a job to `.github/workflows/ci.yml`.

Subcommands such as `pi mcp list` don't load extensions, so they don't show image-provided servers. Use `/mcp` inside a session instead.

---

## Testing

See [docs/TESTING.md](docs/TESTING.md) for smoke checks and an in-session checklist for each image.

---

## Providers

Pi supports multiple providers via API key or subscription login (`/login` inside Pi):

| Provider | Env var |
|---|---|
| Anthropic Claude | `ANTHROPIC_API_KEY` |
| OpenAI | `OPENAI_API_KEY` |
| Google Gemini | `GEMINI_API_KEY` |
| GitHub Copilot | via `/login` |

---

## Building Scratch games

Use the scratch image: `pi --flavour scratch`. It includes the [scratch-mcp](https://github.com/uukelele/scratch-mcp) server along with the `goboscript` compiler and `sb2gs` decompiler. The image registers the MCP server itself, so you don't need an `mcp.json`. A `scratch` entry in your own `~/.pi/agent/mcp.json` overrides the image's.

1. Start Pi and ask it for a game, e.g. *"Make a Scratch game where a cat catches falling apples"*. The agent writes the project in your current directory and builds a `.sb3`.
2. To preview it, run `scratch-preview` in the container on port 3000 (the browser canvas). Either ask the agent to start it in the background (`nohup scratch-preview > /tmp/preview.log 2>&1 &`), or run it from another terminal:

   ```bash
   docker exec -it $(docker ps -q --filter ancestor=ghcr.io/agent-friday-claw/pi-docker:scratch) scratch-preview /pi-workspace
   ```

   It prints a TurboWarp **Play** link for each `.sb3`. Some browsers block turbowarp.org from loading `localhost` (Safari, or Chrome's local-network prompt). If that happens, use the **Download** link and open the file with TurboWarp's *File > Load from your computer*. The `.sb3` is also in your project directory on the host.

Troubleshooting: run `/mcp` in a session to check that `scratch` is connected, or ask the agent to run `project_check_toolchain`. Scratch logins (only needed for publishing) are stored in `~/.pi/scratch-mcp`.

**Upgrading from an earlier version:** older `pi` scripts wrote a `scratch` server into `~/.pi/agent/mcp.json`. Remove that entry (or the whole file, if it holds nothing else) so the minimal image doesn't report a failed server. The `pi` script prints a reminder while the entry is still there.

---

## Pi config persistence

Pi stores settings and session history in `~/.pi`. The `pi` script mounts `$HOME/.pi` on your host to `/root/.pi` in the container, so your sessions persist across runs automatically.
