# GitHub Actions runners on zbox

Runners are declared with `my.github-runners` (implemented in
`nixos/modules/github-runners.nix` on top of nixpkgs'
`services.github-runners`). Every runner instance:

- runs under its own systemd `DynamicUser` (no shared `runner` account),
- is ephemeral: it processes one job, deregisters and starts a fresh
  registration for the next job,
- keeps its state in `/var/lib/github-runner/<entry>` and work directory in
  `/run/github-runner/<entry>`, both cleaned between jobs.

Because runners are ephemeral, `tokenFile` must contain a personal access
token (PAT) or a GitHub App token, not a one-hour runner registration token.

Workflows select a runner with e.g.:

```yaml
runs-on: [self-hosted, nixos, zbox]
```

## Provision a token

Create a PAT that can manage self-hosted runners for the target org/repo:

- organization runner, fine-grained PAT: organization permission
  **Self-hosted runners: Read and write**,
- repository runner, fine-grained PAT: repository permission
  **Administration: Read and write** (the registration-token endpoint requires
  repository Administration write; there is no repository-level
  "Self-hosted runners" fine-grained permission),
- classic PAT: `admin:org` scope for an organization, `repo` scope for a
  repository.

Token files are stored outside the Nix store and never committed:

```sh
sudo install -d -m 700 -o root -g root /var/lib/github-runners/tokens
printf '%s' 'github_pat_...' | sudo tee /var/lib/github-runners/tokens/my-org.token >/dev/null
sudo chmod 600 /var/lib/github-runners/tokens/my-org.token
```

The file must contain only the token, with no trailing newline. The token is
read as root during service startup only; it is hidden from the runner
process. By default `/var/lib/github-runners/tokens/<entry>.token` is used,
so the file name must match the `instances` attribute name unless
`tokenFile` is set on the entry.

## Troubleshooting

### `Http response code: NotFound` from `/actions/runner-registration` (404)

The initial registration worked, jobs ran, and then a later restart failed
with 404 while configuring the runner. This almost always means the token file
contains a **runner registration token** from the "Add new self-hosted runner"
page (valid for one hour and reusable until it expires), not a PAT. Because
the runner is ephemeral, it needs a fresh registration after every job; once
the one-hour registration token expires, the next re-registration returns 404.

Replace the token file's content with a real PAT:

- repository runner, fine-grained PAT: repository permission
  **Administration: Read and write**, or
- organization runner, fine-grained PAT: organization permission
  **Self-hosted runners: Read and write**, or
- classic PAT: `repo` scope (repository runner) or `admin:org` scope
  (organization runner).

Check every runner whose token was copied from the runner download page, not
just the failing one. The wrapper forces `tokenType = "access"`, so a
registration token fails on the very first registration instead of an hour
later.

### `Forbidden` / `403 Resource not accessible by personal access token`

The token is a valid PAT, but lacks permission to create a registration token
for this repository/organization. For a repository-level fine-grained PAT
grant repository **Administration: Read and write** (the "Self-hosted runners"
fine-grained permission only exists at organization level). Alternatively use
a classic PAT with `repo` scope for a repository or `admin:org` for an
organization. Also check the token's resource owner and repository selection
include this repository.

Other common errors:

- `Bad credentials` / `401`: token typo, expired/revoked PAT, or a trailing
  newline in the token file (`printf '%s'` avoids the newline).
- `A runner exists with the same name` is handled by `replace = true`.

## Container jobs

Workflows using `container:` (or invoking Docker directly) need a
Docker-compatible daemon. Set `docker = true` on the runner entry: this
enables the host Docker daemon, adds `pkgs.docker` to the runner's `PATH` and
grants the runner access to the Docker socket.

**Warning:** access to the Docker socket is equivalent to root on zbox. Only
enable it for organizations/repositories whose workflows you trust fully.
Keep `docker` disabled for friends' or otherwise untrusted repositories, or
run those on a separate machine.

Container jobs on NixOS also need the Nix store visible inside the job
container, because the runner injects its dynamically linked Node runtime
from `/nix/store`. Add this to the workflow:

```yaml
container:
  image: ubuntu:latest
  volumes:
    - /nix:/nix:ro
```
