---
id: mounts-volumes
title: Volumes and Mounts
description: Understand the how to add data through mounts safetly.
---

# Mounting Jefferson Lab Filesystem Directories into Containers

When using the JLab base container, it’s important to understand how to access JLab's shared filesystem paths inside your containerized environment. These include `/group`, `/work`, `/volatile`, `/cache`, and `/cvmfs`.

By default, **none of these are mounted automatically** in most container sessions. This is to avoid accidental overwrites or file corruption. You must explicitly mount them using the `-v` option with `podman` or `docker`.

---

## Key Filesystem Locations

| Directory | Description |
|----------|-------------|
| `/group` | Small (~100GB) per-project space for critical configs and team-shared files. **Backed up** via ZFS. ⚠️ **Do not store large files here!** |
| `/work`  | Large, high-I/O storage optimized for software and intermediate output. Some areas may be backed up, but this is not guaranteed. Ideal for caches, container layers, temporary ROOT files, etc. |
| `/volatile` | Temporary storage with purge policy. Use for ephemeral data or files needed only during a job session. |
| `/cache` | Frontend to the tape library. Use with `jput` and `jcache get`. See: https://www.jlab.org/jasmine |
| `/cvmfs` | Read-only access to CVMFS repositories like `jlab.desy.de` or `sft.cern.ch`. Used to provide consistent software stacks. |
| `/mss`   | Tape metadata interface; not typically used directly. See documentation on data movement via `jput`.

---

## Example Mounting Commands

# Mount /group and /work into your container session
```bash
podman run --rm -it \
  -v /group:/group:ro \
  -v /work:/work \
  --userns=keep-id \
  jlab/base:latest
```

# Mount /volatile and /cache for staging scratch files
``` bash
podman run --rm -it \
  -v /volatile:/volatile \
  -v /cache:/cache \
  jlab/base:latest
```