# Why it is built this way

The goals, most important first: easy to update, easy to add apps, reliable, secure, usable by anyone.

| Part | Picked | Why | Looked at |
| --- | --- | --- | --- |
| Kubernetes | [k3s](https://k3s.io) | One command on a normal Debian. Docker can keep running next to it during the move | Talos is tidier to update, but needs the whole machine |
| Git to cluster | [Flux](https://fluxcd.io) | Rolls a failed update back by itself, and opens encrypted secrets without extra parts | Argo CD has the nicer web page, but does not roll back on its own |
| New versions | [Renovate](https://docs.renovatebot.com) | Knows Flux files, shows release notes | |
| App template | `charts/app` in this repo | An app is about 10 lines, and the template is short enough to read | The bjw-s app-template can do more, and asks for more lines |
| Front door | Traefik with the Gateway API | Comes with k3s. The Gateway API is the successor of Ingress | |
| Certificates | cert-manager | Free certificates through DNS, with nothing open to the internet | |
| Secrets | SOPS with age | One key. Encrypted files are safe in a public repo | |
| Storage | plain folders in `/srv/homelab` | You can look at them, copy them, and find them after a reinstall | Longhorn makes sense from three servers up |
| Backup | restic and one short script | Works for every app, because the app is stopped while it is copied | |
| Practice | k3d | The same k3s, inside Docker | |

## How it stays safe

- Only the front door is open: HTTPS, plus DNS and GitLab's SSH if you use them. Nothing needs to be open to the internet.
- Every app has a firewall. Apps cannot reach each other's ports.
- Apps get no access to Kubernetes. The exceptions are Homepage (may look) and Portainer (full control, off by default).
- Apps run without root rights where their image allows it: Homepage, Jellyfin, n8n, ntfy, OpenCloud, Portainer.
- Passwords are encrypted in git and on the server's disk.
- Versions are pinned, so nothing changes without a commit.
- The cluster pulls from git. GitHub has no key to your server.
- `https://flux.your-domain` lets anyone on your network look at what runs. It cannot show secrets or change anything.

## Known limits

- One server is one point of failure. When it is off, everything is off.
- A rollback brings back the old version, not old data. See [updates.md](updates.md).
- Kubernetes and the parts underneath use about 1.5 GB of memory. See [memory.md](memory.md).

## More servers later

k3s can add machines with one command on each. App data stays on the machine where it was made, so an app
does not move by itself when that machine dies. Shared storage solves that, and is only worth it from about
three machines.
