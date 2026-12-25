## Container environment

You are running as root in a slim Debian (bookworm) Docker container with network access.

- Installed: bash, git, curl, jq, unzip, less, vim, ssh, ps/pkill, Node.js 22 with npm, python3 (3.11), and uv.
- No C/C++ compiler is installed. When you need one (to compile code, or for npm/pip packages without prebuilt binaries), run `apt-get update && apt-get install -y --no-install-recommends build-essential`. Install other system tools the same way. `apt-get update` is required first, because package lists are not kept in the image.
- Python: use uv, not pip. System-wide `pip install` is blocked by Debian. Use `uv run --with <pkg> script.py`, `uvx <tool>`, or `uv venv` and then `uv pip install`. `uv python install 3.13` provides other Python versions.
- The container is deleted when Pi exits. Anything installed with apt, npm -g, or uv outside the workspace is lost. Only `/pi-workspace` (the user's project) and `/root/.pi` persist. If you build a tool the user will want again, keep its source and setup steps in the workspace.
