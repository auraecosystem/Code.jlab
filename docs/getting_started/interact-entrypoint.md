---
id: interact-entrypoint
title: Interaction with Containers
description: Explore interactive entrypoints, exec, and logs.
---

## 1. Start and Leave a Container Running

```bash
podman run -dit --name mystay ubuntu:24.04 bash
```
>:information_source: Use podman run --help to learn the `-d` flag runs a container in detachted mode.  

Check it’s running:

```bash
podman ps
```

## 2. Exec Into It

```bash
podman exec -it mystay bash
```

Leave it again:

```bash
exit
```

## 3. Run a Quick Command

```bash
podman exec mystay echo "Hello from inside"
```

## 4. View Container Logs

```bash
podman logs mystay
```

## 5. Stop and Inspect

```bash
podman stop mystay
podman ps
podman container ls -a
```

## 6. Look at Image and Container Layers

```bash
podman image inspect ubuntu:24.04
podman container inspect mystay
```

## 7. Show Image History

```bash
podman history ubuntu:24.04
```
