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

# ---- git: GitHub over HTTPS with $GH_AGENT_TOKEN (set by ./setup in .env), and
# no "dubious ownership" errors on the mounted workspace (owned by the host user).
# The pi wrapper sets the commit identity (see pi-wrapper).
RUN git config --system safe.directory '*' \
 && git config --system credential.https://github.com.helper \
      '!f() { test "$1" = get && test -n "$GH_AGENT_TOKEN" && printf "username=%s\npassword=%s\n" "${GH_AGENT_USERNAME:-x-access-token}" "$GH_AGENT_TOKEN"; }; f' \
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
COPY pi-wrapper /opt/pi-flavour/bin/pi
RUN chmod +x /opt/pi-flavour/bin/pi
ENV PATH="/opt/pi-flavour/bin:${PATH}"

# System-prompt notes: the environment (what's installed, how to add more) and
# port 3000 as the agent's browser canvas (the pi script publishes it).
COPY prompts/ /opt/pi-flavour/prompts/
ENV PI_HOST_URL="http://localhost:3000"
EXPOSE 3000

WORKDIR /pi-workspace
SHELL ["/bin/bash", "-c"]

CMD ["pi"]
