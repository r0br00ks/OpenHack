# Self-hosted deployment

One image, two containers (`docker-compose.yaml`):

- **app** runs OpenHack with `network_mode: none`. It has no route to the internet, the LAN or other containers, and sees cloned code read-only.
- **gateway** runs Caddy. It asks for a password, and for MiniMax and Ollama Cloud it forwards exactly two calls (`POST /v1/chat/completions`, `GET /v1/models`), adding the key. It also holds the writable projects volume.

They talk through unix sockets on a shared volume.

Pentests do not work here by design: they need the Docker socket, which is not mounted.

## Variables (runtime only, never build-time)

| Name | Value |
| --- | --- |
| `BWS_ACCESS_TOKEN` | Bitwarden machine-account token |
| `DASHBOARD_PASSWORD_SECRET_ID` | Bitwarden id of the dashboard password |
| `MINIMAX_SECRET_ID` | Bitwarden id of the MiniMax key |
| `OLLAMA_SECRET_ID` | Bitwarden id of the Ollama key |

## Add a project to scan

```sh
docker exec -it <gateway container> git clone --depth 1 <repo url> /projects/<name>
```

Then choose `/projects/<name>` in the dashboard.
