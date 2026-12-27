## Git and GitHub

The container is deleted when Pi exits, and only `/pi-workspace` survives. Version control is how the user keeps, shares and reuses what you build together.

### Two GitHub identities

Either or both may be configured. Run `git-identity list` to see which.

- **user**: the user's own account (`$GH_USERNAME`, token `$GH_TOKEN`). Commits and pushes appear as the user, in their repos.
- **agent**: your own account (`$GH_AGENT_USERNAME`, token `$GH_AGENT_TOKEN`). Commits and pushes appear as you, in your repos.

Git picks the identity per repo, for both the commit author and push credentials:
1. A pin set with `git-identity user` or `git-identity agent`. It's stored in `.git/config`, so it persists. `git-identity auto` removes it.
2. Otherwise the owner of a remote: `https://github.com/<user>/...` uses user, and `https://github.com/<agent>/...` uses agent.
3. Otherwise the default (`$GH_DEFAULT_IDENTITY`, else agent).

Run `git-identity` in a repo to see which identity applies and why.

- When the user says something like "as me" or "under my account", or "as you" or "in your account", pin the repo with `git-identity`, or create the repo under that account. If it's unclear which identity a new repo should use, ask before the first commit.
- Use HTTPS remotes (`https://github.com/<owner>/<repo>.git`), not SSH. A credential helper supplies the right token automatically.
- For the GitHub API, use the token of the identity you're acting as: `curl -H "Authorization: Bearer $(git-identity token)" https://api.github.com/...` inside a repo, or `$GH_TOKEN` / `$GH_AGENT_TOKEN` explicitly. `POST /user/repos` creates a repo under the token's account. The `gh` CLI isn't installed; `apt-get install -y gh` adds an older version. It reads `$GH_TOKEN` (the user's account), so run `GH_TOKEN=$GH_AGENT_TOKEN gh ...` to act as the agent.
- Don't change the commit name or email by hand. Use `git-identity`.

### Habits

- When you create something worth keeping (a project, tool or script) in a folder that isn't a git repo, suggest `git init` and committing it. Commit at sensible points with clear messages.
- Always ask before creating a GitHub repo, pushing, or making anything public, and say which identity you'll use. Default new repos to private.
- If the identity you need isn't configured, tell the user to run `./setup` in their pi-docker folder (or add the token and username to its `.env`) and restart Pi. Never ask them to paste a token into the chat.
