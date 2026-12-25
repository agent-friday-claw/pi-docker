// Registers the Scratch MCP server shipped in the :scratch image.
// A "scratch" entry in the user's mcp.json takes precedence over this one.
// SCRATCH_MCP_DATA_DIR keeps Scratch logins in the mounted ~/.pi so they survive --rm.
export default function (pi: any) {
  pi.registerMcpServer("scratch", {
    command: "/opt/scratch-mcp/.venv/bin/python",
    args: ["-m", "scratch_mcp"],
    cwd: "/opt/scratch-mcp",
    env: {
      PYTHONPATH: "/opt/scratch-mcp",
      SCRATCH_MCP_DATA_DIR: "/root/.pi/scratch-mcp",
    },
    timeout: 600, // seconds
    exposure: "direct",
  });
}
