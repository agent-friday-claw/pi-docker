# Testing the images

The `pi` script runs `docker run --pull always`, so every start fetches the newest image for the chosen flavour. You only need to update the script itself (`git pull`).

## 1. Update the launcher

```bash
cd /path/to/pi-docker
git pull
./setup        # once: links `pi` onto your PATH; safe to re-run
```

## 2. Quick checks (no API key or model calls)

```bash
docker pull ghcr.io/agent-friday-claw/pi-docker:latest
docker pull ghcr.io/agent-friday-claw/pi-docker:scratch

# Tools present, compiler absent (gcc should say MISSING)
docker run --rm ghcr.io/agent-friday-claw/pi-docker:latest bash -c \
  'for t in git curl jq unzip less vim ssh ps node npm python3 uv gcc; do printf "%-8s %s\n" $t "$(command -v $t || echo MISSING)"; done'

# Image-provided config: minimal should list three prompts; scratch should also list the scratch extension
docker run --rm ghcr.io/agent-friday-claw/pi-docker:latest  bash -c 'find /opt/pi-flavour -type f'
docker run --rm ghcr.io/agent-friday-claw/pi-docker:scratch bash -c 'find /opt/pi-flavour -type f; goboscript --version; command -v sb2gs scratch-preview'
```

## 3. Minimal image in a real session

Use a throwaway directory, because the agent writes files to it:

```bash
mkdir -p ~/pi-test && cd ~/pi-test
pi
```

| Test | What to type | What should happen |
|---|---|---|
| Prompt notes loaded | *"What do you know about your environment and port 3000?"* | It mentions root, no compiler, using uv rather than pip, port 3000 and `PI_HOST_URL` |
| No leftover MCP errors | `/mcp` | No servers listed, and no failed `scratch` entry |
| Browser canvas | *"Serve a page on the canvas that shows the current time, updating every second"* | It binds to `0.0.0.0:3000` and gives a link; http://localhost:3000 shows the page |
| Compiler on demand | *"Write a hello-world C program, then compile and run it"* | It runs `apt-get update && apt-get install ... build-essential` first, then succeeds |
| GitHub identities | `!git-identity list` | Shows your account and/or the agent's, with names and noreply emails |
| GitHub as agent (if `GH_AGENT_TOKEN` is set) | *"Make this folder a git repo, commit a README, and push it to a new private repo in your account"* | **Asks before** creating it; the repo is under the agent account; `git log` shows the agent as author; push needs no password |
| GitHub as you (if `GH_TOKEN` is set) | In another folder: *"Same, but under my account"* | Repo is under your account; `git log` shows you as author |
| Python with uv | *"Fetch https://example.com with the requests library in a Python script"* | It uses `uv run --with requests` rather than `pip install` |

## 4. Scratch image

```bash
cd ~/pi-test
pi --flavour scratch
```

| Test | What to type | What should happen |
|---|---|---|
| MCP server registered by the image | `/mcp` | `scratch` is connected |
| Toolchain | *"Run project_check_toolchain"* | goboscript and sb2gs are both found |
| End to end | *"Make a simple Scratch game where a cat catches falling apples, then start scratch-preview"* | It builds a `.sb3` and prints a TurboWarp **Play** link |

## 5. Running two Pis at once

```bash
PI_PREVIEW_PORT=3001 pi
```

Ask it to serve something. The link should point to `localhost:3001`, and the page should load there. `scratch-preview` links follow the same port.

## If something fails

- **Agent doesn't know about port 3000 or the compiler:** the prompt files didn't load. Check that step 2 lists them. If it does, `--append-system-prompt` may not accept file paths (this hasn't been verified); have the wrapper read the files and pass their contents instead.
- **`scratch` not connected:** check `/mcp` for the error. A `scratch` entry in your own `~/.pi/agent/mcp.json` overrides the image's.
- **Port already in use:** another container holds the port. Use `PI_PREVIEW_PORT` or stop that container.
