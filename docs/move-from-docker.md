# Move from Docker Compose

One app at a time. Docker keeps its own copy of the data, so you can go back until you delete it yourself.

## Before you start

| From the Docker setup | Here |
| --- | --- |
| Nginx Proxy Manager | Replaced. Addresses and certificates come from the app files |
| Tailscale | Runs on the server itself, not in the cluster, so you can still get in when the cluster is broken |
| Portainer | Starts empty. Do not import its data, which describes Docker |
| Prometheus | Starts empty. Its old history is not worth moving |
| Everything else | Moves with its data |

Check that there is room: the data exists twice for a while. `docker system df` and `df -h /` tell you.

An old K3s from an earlier try has to go first. Look at what it holds, then remove it:

```sh
systemctl is-active k3s && sudo k3s kubectl get pods,pvc -A
sudo /usr/local/bin/k3s-uninstall.sh     # deletes that old cluster and its data
```

## Step 1: put the cluster next to Docker

Nginx Proxy Manager still uses ports 80 and 443, so give the cluster other ones for now. In
`clusters/server/settings.yaml`:

```yaml
  HTTP_PORT: "8080"
  HTTPS_PORT: "8443"
```

Then follow "Install it on a server" in the [README](../README.md). Homepage and Grafana now run in both
places. Look at the new one: `https://home.your-domain:8443`.

## Step 2: move one app

Uptime Kuma first. It is small, and nothing depends on it.

```sh
# 1. Which version runs now? Put the same one in apps/uptime-kuma/app.yaml.
#    First move, then update. Never both at once.
docker inspect homelab-uptime-kuma-1 --format '{{index .Config.Labels "org.opencontainers.image.version"}} {{.Config.Image}}'

# 2. Switch the app on in clusters/server/apps/kustomization.yaml, commit, push, and wait until it runs.
./homelab status

# 3. Stop the Docker one and copy its data.
docker compose stop uptime-kuma
./homelab import uptime-kuma data homelab_uptime-kuma-data
sudo k3s kubectl -n apps scale deploy uptime-kuma --replicas=1
```

4. In Nginx Proxy Manager, edit the app's proxy host: scheme `https`, the server's address, port `8443`.
   The app keeps its old name in the browser.
5. Use the app for a day or two. Then do the next one.

**To go back:** put the proxy host back the way it was, and `docker compose start uptime-kuma`.

## What to copy for each app

In this order. The Docker volume names start with `homelab_`.

| App | Import | Watch out |
| --- | --- | --- |
| uptime-kuma | `data` from `homelab_uptime-kuma-data` | Its next update is version 2, which converts the database |
| ntfy | `data` from `homelab_ntfy-data` | |
| jellyfin | `config` from `homelab_jellyfin-config` | Set `MEDIA_PATH` in the settings |
| n8n | `data` from `homelab_n8n-data` | Holds the key for your saved logins, so copy all of it |
| home-assistant | `config` from `homelab_home-assistant-config` | In `configuration.yaml`, add `10.42.0.0/16` under `trusted_proxies` |
| opencloud | `config` and `data` from `homelab_opencloud-config` and `homelab_opencloud-data` | Keeps its old admin password |
| obsidian | `vault` from its folder, `state` from `homelab_obsidian-sync-state` | |
| immich | `library`, `database` and `models` from `homelab_immich-library`, `homelab_immich-database`, `homelab_immich-model-cache` | Before you switch it on, run `./homelab secret immich` and set both passwords to your old `DB_PASSWORD` |
| gitlab | `config`, `data` and `logs` from `homelab_gitlab-config`, `homelab_gitlab-data`, `homelab_gitlab-logs` | Must be exactly the same version |
| Grafana | see below | |
| adguard | `conf` and `work` from `homelab_adguard-conf`, `homelab_adguard-work` | Last. Read [adguard.md](adguard.md) |

An app with more than one folder: import them all, then start it once.

Grafana comes with ready-made dashboards. If you built your own, export each one in the old Grafana
(Share > Export) and import it in the new one.

## Step 3: the front door

When all web apps are over:

```sh
docker compose stop nginx-proxy-manager
```

Set the ports in `clusters/server/settings.yaml` back to `80` and `443`, commit, push. Then get real
certificates: put your Cloudflare token in with `./homelab secret gateway`, and set `CERT_ISSUER: letsencrypt`.

## Step 4: Tailscale on the server

```sh
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up --advertise-routes=SERVER_IP/32
```

Approve the route in the Tailscale admin page. Your phone then reaches every app from anywhere.

## Step 5: clean up

After some weeks without trouble, and with a tested restore, remove Docker and its volumes.
