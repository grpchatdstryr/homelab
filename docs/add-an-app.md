# Add an app

Three commands. This example adds [Vikunja](https://vikunja.io), a to-do list:

```sh
./homelab new vikunja vikunja/vikunja:1.0.0 3456 /app/vikunja/files
./homelab try vikunja            # optional: start it in the practice cluster first
git add . && git commit -m "Add Vikunja" && git push
```

You find the image, port and folder in the app's own Docker instructions. A minute after the push it
runs at `https://vikunja.your-domain`, with HTTPS, a tile on Homepage, a firewall and nightly backups.

## What the command made

One file, `apps/vikunja/app.yaml`. The part that matters:

```yaml
  values:
    image: vikunja/vikunja:1.0.0     # always a real version, never :latest
    port: 3456                       # where its web page listens
    storage:
      data: { path: /app/vikunja/files, size: 5Gi }
```

## From Docker Compose to an app file

| In `compose.yml` | In `app.yaml` |
| --- | --- |
| `image:` | `image:` |
| `ports: "8080:3000"` | `port: 3000` (the number on the right) |
| `environment:` | `env:` |
| `volumes: data:/config` | `storage: { data: { path: /config, size: 5Gi } }` |
| `volumes: /srv/media:/media` | `storage: { media: { path: /media, hostPath: /srv/media } }` |
| `command:` | `args:` |
| a password | `secret:` (see below) |
| a second container, like a database | `sidecars:` (see `apps/immich/app.yaml`) |

[charts/app/values.yaml](../charts/app/values.yaml) lists every setting with an explanation.
Two that are worth adding:

- `health: /some/path` is a page that answers 200 when the app is well. Without it, an update counts as
  good as soon as the port opens.
- `user: 1000` runs the app without root rights. Try it, and leave it out if the app does not start.

## Passwords

1. Copy `apps/opencloud/secret.example.yaml` to your app's folder and change the names.
   `<generate>` makes a random password. `<ask>` asks you.
2. Add `secret: your-app` to `app.yaml`.
3. Run `./homelab init`. It only makes what is missing.

## An app that has its own Helm chart

Look at `apps/monitoring/app.yaml`: point at the chart, set its values, and add the label `chart: own`.
Plain Kubernetes files work too. Put them in the app's folder and list them in its `kustomization.yaml`.
