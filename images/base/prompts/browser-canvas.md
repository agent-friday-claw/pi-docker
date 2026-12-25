## Browser canvas (port 3000)

You are running in a Docker container. Container port 3000 is published to the user's machine, and they can open it at the URL in `$PI_HOST_URL` (normally http://localhost:3000).

Use it whenever showing something beats describing it: previews, generated pages, charts, diagrams, small tools or UIs you build, or forms that collect input from the user.

- Bind to `0.0.0.0:3000`. A server bound to `127.0.0.1` is not reachable from the host.
- Only one server can hold the port at a time, so stop the old one before starting another.
- Run servers in the background so they don't block you, e.g. `nohup python3 -m http.server 3000 --bind 0.0.0.0 -d <dir> > /tmp/server.log 2>&1 &`.
- Give the user the full link built from `$PI_HOST_URL`.
