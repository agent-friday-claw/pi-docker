# Minimal Pi image (published as :latest / :minimal).
# Flavour images (e.g. images/scratch) build FROM this and add their tooling.
#
# Kept slim on purpose: the agent runs as root with network access, so it can
# apt-get install heavier tools (e.g. build-essential) on demand. See
# prompts/environment.md for what the agent is told.

FROM node:22-bookworm-slim

# --no-install-recommends skips ~95 MB of extras (dev headers, man pages,
# gnupg, codecs) without dropping any of the tools below.
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash \
    ca-certificates \
    curl \
    git \
    jq \
    less \
    openssh-client \
    procps \
    python3 \
    unzip \
    vim \
    && rm -rf /var/lib/apt/lists/*

# ---- git: two GitHub identities from .env (the user's account and the agent's
# own account; see git-identities). The "pi" credential helper answers with the
# token for whichever account git asks for; the pi wrapper sets up per-account
# commit identities at startup; `git-identity` shows or pins them per repo.
# safe.directory: the mounted workspace is owned by the host user, not root.
RUN git config --system safe.directory '*' \
 && git config --system credential.https://github.com.helper pi \
 && git config --system init.defaultBranch main

# Install Pi coding agent
RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent

# ---- uv: Python package/env manager (replaces pip, which Debian blocks for
# system-wide installs) and source of any Python version via `uv python`.
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/
ENV UV_PYTHON_INSTALL_DIR=/opt/uv/python \
    UV_TOOL_DIR=/opt/uv/tools \
    UV_TOOL_BIN_DIR=/usr/local/bin \
    UV_LINK_MODE=copy

# Flavour hook: the wrapper loads every extension/skill under /opt/pi-flavour,
# so flavour images provide their own config (MCP servers, skills) without
# touching the user's mounted ~/.pi.
RUN mkdir -p /opt/pi-flavour/bin /opt/pi-flavour/extensions /opt/pi-flavour/skills /opt/pi-flavour/prompts
RUN mkdir -p /opt/pi-flavour/lib
COPY pi-wrapper /opt/pi-flavour/bin/pi
COPY git-identity git-credential-pi /opt/pi-flavour/bin/
COPY git-identities /opt/pi-flavour/lib/
RUN chmod +x /opt/pi-flavour/bin/*
ENV PATH="/opt/pi-flavour/bin:${PATH}"

# System-prompt notes: the environment (what's installed, how to add more) and
# port 3000 as the agent's browser canvas (the pi script publishes it).
COPY prompts/ /opt/pi-flavour/prompts/
ENV PI_HOST_URL="http://localhost:3000"
EXPOSE 3000

WORKDIR /pi-workspace
SHELL ["/bin/bash", "-c"]

CMD ["pi"]
