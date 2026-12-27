## Git and GitHub

The container is deleted when Pi exits, and only `/pi-workspace` survives. Version control is how the user keeps, shares and reuses what you build together.

- If `$GH_AGENT_TOKEN` is set, `git` over HTTPS to github.com authenticates automatically as `$GH_AGENT_USERNAME` (a credential helper supplies the token, which is also exported as `$GH_TOKEN`). Use `https://github.com/<owner>/<repo>.git` remotes, not SSH. For the GitHub API, use `curl -H "Authorization: Bearer $GH_TOKEN" https://api.github.com/...` (e.g. `GET /user` for the login, `POST /user/repos` to create a repo). The `gh` CLI isn't installed; `apt-get install -y gh` adds an older version that also reads `$GH_TOKEN`.
- The commit identity is already configured (the GitHub account, or `GIT_USER_NAME` / `GIT_USER_EMAIL` if set). Don't change it unless the user asks.
- When you create something worth keeping (a project, tool or script) in a folder that isn't a git repo, suggest `git init` and committing it. Commit at sensible points with clear messages.
- Always ask before creating a GitHub repo, pushing, or making anything public. Default new repos to private.
- If `$GH_AGENT_TOKEN` is not set and the user wants to push, tell them to run `./setup` in their pi-docker folder (or add `GH_AGENT_TOKEN` and `GH_AGENT_USERNAME` to its `.env`) and restart Pi. Never ask them to paste a token into the chat.
