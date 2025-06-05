---
id: logging-debug
title: Debugging and Logging
description: Common ways to troubleshoot containers.
---

## 1. View Logs

```bash
podman logs <container-name>
```

Use with long-running or background processes.

## 2. Debug an EntryPoint

Use `--entrypoint` to override default command:

```bash
podman run -it --entrypoint /bin/bash ubuntu:24.04
```

## 3. Investigate Filesystem

You can mount filesystems with known data:

```bash
podman run -it --mount type=bind,source=/group,target=/mnt,readonly ubuntu:24.04
ls /mnt
```

## 4. View Process Tree

```bash
podman top <container-name>
```

Useful for checking if your service is still running.

## 5. Inspect Internals

```bash
podman inspect <container-name>
```

Shows full JSON definition including mounts, environment, command, and process state.

---
