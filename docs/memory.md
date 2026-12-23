# How much memory it needs

Measured on a test cluster, freshly installed and with nobody using it. Real use needs more, above all
Immich while it looks through new photos, and GitLab.

| Part | Idle | Plan for |
| --- | --- | --- |
| Kubernetes, Flux, front door, certificates | about 1.5 GB | 2 GB |
| Grafana and Prometheus | 0.9 GB | 1.5 GB |
| GitLab | 2.9 GB | 6 GB |
| Immich, all four parts | 0.9 GB | 4 GB |
| Home Assistant | 0.35 GB | 1 GB |
| OpenCloud | 0.25 GB | 0.5 GB |
| Jellyfin | 0.2 GB | 1 GB, more while it converts video |
| n8n | 0.5 GB | 1 GB |
| Uptime Kuma, Homepage | 0.15 GB each | 0.5 GB together |
| ntfy, AdGuard, Portainer | 0.02 GB each | 0.3 GB together |
| **Everything** | **about 8 GB** | **about 18 GB** |

A server with 24 GB runs all of it. With 16 GB, leave GitLab off.
