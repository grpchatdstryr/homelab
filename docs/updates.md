# Updates

## How an update goes

1. On Saturday morning, Renovate looks for new versions and opens one pull request per app.
2. GitHub starts a small cluster and checks that the new version really starts.
3. You read the release notes in the pull request, and press merge.
4. Within a minute the cluster downloads the new version, backs up the app's data, and swaps.
5. If the new version is not healthy in time, the old one comes back by itself, and ntfy tells you.

Nothing changes in the cluster until you merge.

### Set it up once

Install the free [Renovate app](https://github.com/apps/renovate) on your repo. It reads
[renovate.json](../renovate.json).

## What happens to the app while it updates

| What goes wrong | What you notice |
| --- | --- |
| Nothing | Apps with data are gone for some seconds: stop, back up, start. Homepage has no gap |
| The new version cannot be downloaded | Nothing. The old one keeps running |
| The backup fails | Nothing lasting. The update stops and the old one runs on |
| The new version does not start | The app is down until its `timeout` (5 to 40 minutes, set per app), then the old one is back |

Most apps cannot keep the old copy running next to the new one, because two copies would write to the
same files and damage them.

## Going back

| Situation | Do this |
| --- | --- |
| The update failed and was rolled back | Nothing is urgent. Close it off with "Revert" on the pull request, so git says what runs |
| The new version runs, but you do not like it | Press "Revert" on the pull request and merge that |
| The old version complains that its data is too new | Also run `./homelab restore APP`. Pick the backup from just before the update with `./homelab backups APP` |

The last row matters for apps with a database, such as Immich, n8n and GitLab. A new version often changes
the database, and an old version cannot read it any more. Going back to an old version does not undo that,
the backup does. You lose what was added after the update.

To try the same version again after a rollback: `./homelab retry APP`.

## Merge on its own?

Small fixes for simple apps can merge themselves. See the last rule in `renovate.json`. Leave Immich, GitLab
and other apps with a database out of it.

## GitLab

GitLab may not skip versions. Its [upgrade path](https://docs.gitlab.com/update/upgrade_paths/) names the
versions you must stop at. Merge one step, wait until **Admin > Monitoring > Background migrations** is
empty, then merge the next.

## Kubernetes itself

Flux and the other parts underneath update with a pull request, like an app. Kubernetes (k3s) needs one
command on the server after you merge its pull request:

```sh
git pull && ./homelab up
```

Apps keep running while k3s restarts. Move up one minor version at a time (1.37 to 1.38, not to 1.39).

## Debian

```sh
sudo apt install unattended-upgrades
```

This installs security fixes by itself.
