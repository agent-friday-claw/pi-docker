# Scratch flavour (published as :scratch). Builds on the minimal image.
ARG BASE_IMAGE=ghcr.io/agent-friday-claw/pi-docker:latest

# ---- Stage 1: Build goboscript (Rust, needs nightly) ----
# Pinned to bookworm to match the runtime image's glibc / libssl.
FROM rustlang/rust:nightly-bookworm-slim AS rust-builder

ARG GH="https://github.com"
ARG GOBO_REPO="aspizu/goboscript"

RUN apt-get update && apt-get install -y git pkg-config libssl-dev && rm -rf /var/lib/apt/lists/*

# --locked uses goboscript's Cargo.lock so dependency drift can't break the build
RUN cargo install --locked --git "${GH}/${GOBO_REPO}"

# ---- Stage 2: Scratch runtime on top of the minimal image ----
FROM ${BASE_IMAGE}

ARG GH="https://github.com"
ARG MCP_REPO="uukelele/scratch-mcp.git"
ARG SB2GS_REPO="aspizu/sb2gs"

RUN apt-get update && apt-get install -y espeak-ng && rm -rf /var/lib/apt/lists/*

# ---- uv: provides the Python versions the Scratch tools need ----
# Debian's python3 is 3.11; scratch-mcp needs >=3.12 and sb2gs needs >=3.14.
# Use uv-managed interpreters at fixed paths so they exist at runtime.
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/
ENV UV_PYTHON_INSTALL_DIR=/opt/uv/python \
    UV_PYTHON_PREFERENCE=only-managed \
    UV_TOOL_DIR=/opt/uv/tools \
    UV_TOOL_BIN_DIR=/usr/local/bin \
    UV_LINK_MODE=copy

# sb2gs (goboscript decompiler) is a Python package, not a Rust crate
RUN uv tool install --python 3.14 "git+${GH}/${SB2GS_REPO}"

# goboscript (compiler) from Stage 1
COPY --from=rust-builder /usr/local/cargo/bin/goboscript /usr/local/bin/goboscript

# Scratch MCP server
RUN git clone "${GH}/${MCP_REPO}" /opt/scratch-mcp \
    && cd /opt/scratch-mcp \
    && uv sync --frozen --no-dev --python 3.12

# Preview helper: serves .sb3 files on port 3000 for TurboWarp
COPY scratch-preview /usr/local/bin/scratch-preview
RUN chmod +x /usr/local/bin/scratch-preview

# Image-provided Pi config: an extension that registers the scratch MCP server
# (loaded by the base image's pi wrapper).
COPY pi-flavour/ /opt/pi-flavour/
