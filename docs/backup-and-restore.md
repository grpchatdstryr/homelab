# Backup and restore

Every night at 03:30, each app stops for a moment, its data is copied with [restic](https://restic.net),
and it starts again. The same happens right before every update. Backups are encrypted, and unchanged
files are not copied twice. Kept: the last 5, 7 days, 4 weeks, 6 months.

```sh
./homelab backup              # all apps, now
./homelab backup immich       # one app
./homelab backups immich      # list
./homelab restore immich      # put the newest one back
./homelab restore immich 1aa67dd3   # or a certain one
```

## Must do: a second place

By default the backups are on the same server, in `/var/backups/homelab`. That helps against a bad update,
not against a dead disk. Pick one in `clusters/server/settings.yaml`:

- **A second disk or a NAS folder.** Mount it on the server and set `BACKUP_PATH` to it.
- **Cloud storage.** Set `BACKUP_REPOSITORY`, for example `s3:https://s3.example.com/my-bucket` or
  `b2:my-bucket:homelab`. Add the login with `./homelab secret backup`, under the names that
  [restic's guide](https://restic.readthedocs.io/en/stable/030_preparing_a_new_repo.html) gives.

## Must do: save two things in your password manager

- The key in `~/.config/homelab/age.key`. It opens every secret in this repo.
- The backup password: `./homelab password backup`.

## What is not backed up

- Folders that already live on the server, such as Jellyfin's films
- Caches, GitLab's logs, and Prometheus history

## The server died

1. Install Debian on a new machine. Mount the backup disk, if you use one.
2. Clone this repo, put the key back in `~/.config/homelab/age.key`, run `./homelab up`.
   All apps start, empty.
3. Run `./homelab restore APP` for each app.

If only Kubernetes broke and the disk is fine, step 2 is enough: the apps find their old folders in
`/srv/homelab`.

**Practise this once.** A backup that was never restored is a hope, not a backup.
