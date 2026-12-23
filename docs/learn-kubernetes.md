# Learn Kubernetes with this homelab

Do this on the practice cluster (`./homelab practice up`). You cannot break anything that matters.

## The idea

You do not tell Kubernetes what to **do**. You tell it what you **want**, and it keeps comparing that with
what is there. It is a thermostat, not a light switch.

```mermaid
flowchart LR
    want["What you want<br/>(files in git)"] --> compare{"Same?"}
    have["What is running"] --> compare
    compare -- no --> fix["Fix the difference"] --> have
    compare -- yes --> wait["Look again later"] --> compare
```

Two of these loops run here. **Flux** compares git with the cluster. **Kubernetes** compares the cluster's
wishes with the programs that really run.

## From Docker to Kubernetes

| Docker Compose | Kubernetes | In plain words |
| --- | --- | --- |
| container | Pod | One running copy of an app |
| service with `restart:` | Deployment | "Keep one of these running" |
| service name | Service | A steady name for pods that come and go |
| Nginx Proxy Manager host | HTTPRoute | "This address belongs to that app" |
| volume | PersistentVolumeClaim | "I need a folder that stays" |
| config file mount | ConfigMap | Settings |
| `.env` with passwords | Secret | Passwords |
| project | Namespace | A room that keeps things apart |
| `docker compose up` | commit and push | Flux does the rest |

## How one visit travels

```mermaid
flowchart LR
    you["Your browser<br/>status.localhost"] --> gw["Gateway<br/>opens HTTPS"] --> route["HTTPRoute<br/>finds the app"] --> svc["Service<br/>finds the pod"] --> pod["Pod<br/>Uptime Kuma"] --> pvc["Folder on disk"]
```

## Things to try

`kubectl` comes with Docker Desktop. On Linux, install it from your package manager.

**1. Look around.**

```sh
kubectl get pods -A                          # everything that runs
kubectl -n apps get deploy,svc,httproute,pvc # the parts of your apps
kubectl -n apps describe pod -l homelab/app=uptime-kuma   # read "Events" at the bottom
kubectl -n apps logs deploy/uptime-kuma
```

**2. Kill an app and watch it come back.** Keep the first command running in a second window.

```sh
kubectl -n apps get pods -w
kubectl -n apps delete pod -l homelab/app=uptime-kuma
```

A new pod appears within seconds, with the same data. Nobody restarted it: the Deployment noticed.

**3. See what a small app file turns into.**

```sh
kubectl -n apps get deploy uptime-kuma -o yaml
```

Compare it with `apps/uptime-kuma/app.yaml` and with the template in `charts/app/templates/deployment.yaml`.

**4. Change something by hand, and see who wins.**

```sh
kubectl -n apps delete service uptime-kuma      # the page stops working
./homelab retry uptime-kuma                     # ask Flux to look now. By itself it looks every hour
kubectl -n apps get service uptime-kuma         # it is back
```

Git wins. A cluster that people change by hand is a cluster that nobody can rebuild.

**5. Break an update on purpose.** Make your own branch of this repo, so that your practice cluster follows it:

```sh
git switch -c my-experiments && git push -u origin my-experiments
./homelab practice up                          # now follows your branch
```

In `apps/uptime-kuma/app.yaml`, change the image to `nginx:1.29-alpine`, which is a web server and not Uptime
Kuma. Set `timeout: 1m`, so that you do not wait long. Commit, push, and watch:

```sh
kubectl -n apps get helmrelease,pods -w
```

The new pod never gets healthy. After a minute the old version is back, and `./homelab status` says
"rollback succeeded". That is the whole safety net in one picture.

**6. Open a pod and look out.**

```sh
kubectl -n apps exec -it deploy/uptime-kuma -- bash
curl -m 3 http://ntfy            # nothing: the firewall keeps apps apart
curl -m 3 http://example.com     # the internet works
```

## When something is wrong

Go from the outside in, and stop at the first thing that is not right:

```mermaid
flowchart TD
    a["./homelab status"] --> b{"Layers OK?"}
    b -- no --> b1["kubectl -n flux-system describe kustomization NAME"]
    b -- yes --> c{"App OK?"}
    c -- no --> c1["kubectl -n apps describe helmrelease NAME"]
    c -- yes --> d{"Pod Running?"}
    d -- no --> d1["kubectl -n apps describe pod ..., read Events"]
    d -- yes --> e["kubectl -n apps logs deploy/NAME"]
```

| You see | It usually means |
| --- | --- |
| `ImagePullBackOff` | The image name or version does not exist |
| `CrashLoopBackOff` | The app starts and dies. Read its logs |
| `Evicted`, or many pods `Pending` | The disk is nearly full. Free some space (`docker system prune` on a laptop) and wait five minutes |
| `Pending` | No room, or the folder could not be made |
| `CreateContainerConfigError` | A Secret is missing |
| Running, but `0/1` ready | It runs but does not pass its health check yet |

## Next

- [Kubernetes basics](https://kubernetes.io/docs/tutorials/kubernetes-basics/), the official tour
- [k9s](https://k9scli.io), a fast way to look around a cluster in the terminal
- `kubectl explain deployment.spec.strategy` explains any field, right there
