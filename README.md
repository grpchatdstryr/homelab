# Homelab

A Kubernetes homelab that is easy to install, easy to update, and hard to break.
Git decides what runs: change a file, and the cluster follows.

```mermaid
flowchart LR
    subgraph github [GitHub]
        bot["Renovate finds<br/>a new version"] --> pr["Pull request<br/>with release notes"]
        pr --> test["Check: does the new<br/>version start?"]
        test --> merge["You press merge"]
    end
    subgraph server [Your server]
        merge --> flux["Flux sees<br/>the change"]
        flux --> pull["Downloads the new version<br/>(old one still running)"]
        pull --> save["Backs up<br/>the app's data"]
        save --> swap["Swaps old for new"]
        swap --> ok{"Healthy?"}
        ok -- yes --> done["Done"]
        ok -- no --> back["Old version comes back<br/>by itself"]
    end
    back --> phone["Message on<br/>your phone"]
```

## Try it on your laptop first

You need [Docker](https://docs.docker.com/get-started/get-docker/) running, with about 4 GB of memory and
15 GB of disk to spare. Made for macOS and Linux.

```sh
git clone https://github.com/grpchatdstryr/homelab && cd homelab
./homelab practice up
```

Open <https://home.localhost> in Chrome or Firefox. The browser warns about the certificate, because it
is home made. That is fine here.

Break things. Then throw it all away with `./homelab practice down`.
[docs/learn-kubernetes.md](docs/learn-kubernetes.md) has things to try.

## Install it on a server

You need one machine with Debian or Ubuntu and a copy of this repo on GitHub that is yours (fork it).

1. **Your values.** Edit [clusters/server/settings.yaml](clusters/server/settings.yaml): domain, time zone.
2. **Your secrets.** Run `./homelab init`. It makes a key and passwords, and encrypts them so that they
   are safe in a public repo. Save the key in your password manager.
3. **Commit and push.**
4. **On the server:** clone your repo, copy the key to `~/.config/homelab/age.key`, and run `./homelab up`.
5. **Names.** Point `*.your-domain` at the server in your DNS. [docs/adguard.md](docs/adguard.md) shows how.

Coming from Docker Compose? Follow [docs/move-from-docker.md](docs/move-from-docker.md) instead.

## Every day

| I want to | Do this |
| --- | --- |
| Switch an app on or off | Edit [clusters/server/apps/kustomization.yaml](clusters/server/apps/kustomization.yaml), commit, push |
| Add a new app | `./homelab new NAME IMAGE PORT FOLDER` ([more](docs/add-an-app.md)) |
| Update an app | Merge its pull request ([more](docs/updates.md)) |
| Undo an update | Press "Revert" on that pull request |
| See what is running | `./homelab status`, or `https://flux.your-domain` |
| Get data back | `./homelab restore APP` ([more](docs/backup-and-restore.md)) |

Run `./homelab` to see all commands.

## Where things are

```text
homelab                 the command-line tool
clusters/server/        YOUR settings, secrets and list of apps. Change this folder
clusters/practice/      the same for the laptop
apps/                   one small folder per app
charts/app/             the template that turns a small app file into Kubernetes objects
platform/               the parts underneath: Flux, certificates, front door, backups
docs/                   how-to guides
```

## Apps

| App | Address | Notes |
| --- | --- | --- |
| Homepage | `home` | finds the other apps by itself |
| Grafana and Prometheus | `grafana` | charts and alerts |
| Uptime Kuma | `status` | |
| ntfy | `notify` | also carries the cluster's own alerts |
| Jellyfin | `jellyfin` | |
| n8n | `n8n` | |
| Home Assistant | `homeassistant` | |
| OpenCloud | `opencloud` | |
| Immich | `immich` | |
| GitLab | `gitlab` | heavy, off by default |
| Obsidian Sync | none | needs an Obsidian Sync subscription |
| Portainer | `portainer` | optional, needs full control of the cluster |
| AdGuard Home | `adguard` | DNS for your network, read its guide first |

[docs/design.md](docs/design.md) explains why each part was picked and what was left out.
