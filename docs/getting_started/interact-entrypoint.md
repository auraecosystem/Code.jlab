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

## 4. Determine an EntryPoint

Whenever you run a container, there is some entrypoint that is the entry into the container.  
```bash
docker image inspect python:3.11 --format='{{.Config.Entrypoint}}'

```
>:information_source: If it returns [] or null, then the image has no ENTRYPOINT, and Docker will default to the CMD instruction instead. So you can also see what the `CMD` is for a container

```bash
docker image inspect ubuntu:24.04 --format='Entrypoint: {{.Config.Entrypoint}}, Cmd: {{.Config.Cmd}}'

```

For an image like python-slim:3.11, the entrypoint is python.  This can be overridden with `--entrypoint`.  Search for the official python container and find the 3.11-slim tag.  

```bash
podman run -it --entrypoint /bin/bash python:3.11-slim
```
>:information_source You can set your own entrypoint when you build your container.  This can be useful to run an analysis configuration or start a replay.
