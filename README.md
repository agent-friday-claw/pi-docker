# pi-docker

Docker images for [Pi coding agent](https://github.com/badlogic/pi-mono/tree/main/packages/coding-agent) by [@badlogic](https://github.com/badlogic).

Built via GitHub Actions and published to GHCR as one image name with a tag per flavour:

| Flavour | Tags | Contents |
|---|---|---|
| minimal | `latest`, `minimal`, `minimal-<sha>`, `<sha>` | Pi, Node.js, Python + uv, git and core CLI tools |
| scratch | `scratch`, `scratch-<sha>` | minimal + Scratch tooling and the scratch MCP server |

## Quick start

**1. Clone this repo (or just grab the `pi` script and `.env.example`):**

```bash
git clone https://github.com/agent-friday-claw/pi-docker.git
cd pi-docker
```

**2. Set up your API key:**

```bash
cp .env.example .env
# edit .env and fill in ANTHROPIC_API_KEY (or whichever provider you use)
```

**3. Run Pi from any project directory:**

```bash
# Make the script executable (once)
chmod +x /path/to/pi-docker/pi

# Then run from your project
cd ~/my-project
/path/to/pi-docker/pi
```

Pi will open with `/pi-workspace` mapped to your current directory.

---

## The `pi` script

The `pi` script is a convenience wrapper around `docker run`. It:

- Loads API keys from a `.env` file in the same directory as the script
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

### Tip: add it to your PATH

For convenient access from anywhere:

```bash
# In ~/.bashrc or ~/.zshrc
export PATH="/path/to/pi-docker:$PATH"
```

Then just run `pi` from any directory.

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

Each image provides its own Pi config, so the `pi` script never writes to your `~/.pi`. In the image, `pi` is a small wrapper (`/opt/pi-flavour/bin/pi`) that loads every directory in `/opt/pi-flavour/extensions/` (with `-e`) and `/opt/pi-flavour/skills/` (with `--skill`), and appends every `/opt/pi-flavour/prompts/*.md` to the system prompt. The base image's prompts tell the agent what's installed and how to add more (`environment.md`), and about port 3000 (`browser-canvas.md`). The scratch image adds an extension to `/opt/pi-flavour/extensions/` that registers the `scratch` MCP server. To add a new flavour, create `images/<name>/` with a Dockerfile `FROM` the minimal image, copy its config into `/opt/pi-flavour/`, and add a job to `.github/workflows/ci.yml`.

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
