# Minimal Pi image (published as :latest / :minimal).
# Flavour images (e.g. images/scratch) build FROM this and add their tooling.

FROM node:22-bookworm-slim

RUN apt-get update && apt-get install -y \
    git \
    bash \
    curl \
    vim \
    build-essential \
    python3 \
    python3-pip \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Install Pi coding agent
RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent

# Flavour hook: the wrapper loads every extension/skill under /opt/pi-flavour,
# so flavour images provide their own config (MCP servers, skills) without
# touching the user's mounted ~/.pi. Empty in the minimal image.
RUN mkdir -p /opt/pi-flavour/bin /opt/pi-flavour/extensions /opt/pi-flavour/skills /opt/pi-flavour/prompts
COPY pi-wrapper /opt/pi-flavour/bin/pi
RUN chmod +x /opt/pi-flavour/bin/pi
ENV PATH="/opt/pi-flavour/bin:${PATH}"

# Port 3000 is the agent's browser canvas: anything it serves there on 0.0.0.0
# is reachable from the host (the pi script publishes it).
COPY prompts/ /opt/pi-flavour/prompts/
ENV PI_HOST_URL="http://localhost:3000"
EXPOSE 3000

WORKDIR /pi-workspace
SHELL ["/bin/bash", "-c"]

CMD ["pi"]
