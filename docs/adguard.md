# AdGuard Home and DNS

AdGuard turns names into addresses for your whole network. That makes it special: when it is down, nothing
at home finds the internet.

**It is the one app that fits the cluster least.** It works here, but a small separate device, such as a
Raspberry Pi, is a better home for it one day. Then the server can restart without taking the network along.

## Must do first: the server itself must not use AdGuard

Otherwise the server needs AdGuard to download AdGuard. Give the server a public DNS server in
`/etc/resolv.conf` (or in `/etc/network/interfaces` as `dns-nameservers 1.1.1.1 9.9.9.9`):

```text
nameserver 1.1.1.1
nameserver 9.9.9.9
```

Check it: `getent hosts ghcr.io` still answers while AdGuard is stopped.

## Switch it on

1. Stop the Docker one, because only one program can have port 53: `docker compose stop adguard-home`
2. Remove the `#` in front of `adguard` in `clusters/server/apps/kustomization.yaml`, commit, push.
3. New install: open `https://adguard.your-domain` and follow its steps. Keep web port `3000` and DNS port `53`.
   Moving over: import `conf` and `work`, see [move-from-docker.md](move-from-docker.md).
4. Ask it something from your laptop: `nslookup example.com SERVER_IP`

Until AdGuard answers, set the devices that use it back to automatic DNS.

## Names for your apps

One DNS rewrite covers every app, now and later. In AdGuard: **Filters > DNS rewrites**:

```text
*.homelab.example.com  ->  SERVER_IP
```

No AdGuard? A public DNS record `*.homelab.example.com` that points at the server's home address works too.
Only devices at home can reach that address.
