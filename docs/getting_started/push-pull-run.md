---
id: push-pull-run
title: Pull, Inspect, and Run Containers
description: Learn to configure your container environment and run containers interactively
---

## 1. Setup: View Your Podman Storage Tree

Before running containers, inspect where Podman stores its image and container data.

```bash
podman info --format 'Graph Root: {{.Store.GraphRoot}}, RunRoot: {{.Store.RunRoot}}'
tree -L 1 /scratch/$USER/.local/share/containers/storage/
```

You should see directories like `overlay/`, `overlay-images/`, and `volumes/`.

## 2. Pull an Image

Start with a simple base image like Ubuntu v24.04 LTS (Long-term support).

```bash
podman pull ubuntu:24.04
```

List all images:

```bash
podman images
```
>:information_source: Notice the relatively small size at ~80MB.  This is a minimal image lacking many of the ammenities you may be used to including X11-utils.

## 3. Run Your First Container

```bash
podman run -it --name firstdemo ubuntu:24.04
```

Once inside:

```bash
ls
ls -a
```

Exit the container:

```bash
exit (or use Ctrl + D)
```

List containers:
```bash
podman container ls
```

>:information_source: Notice no containers are listed.  Only running containers are shown with `ls` alone.

List containers (running and exited):

```bash
podman container ls -a
```

## 4. Try a Disposable Container

```bash
podman run -it --rm --name tempdemo ubuntu:24.04
```

Exit again and verify the container is gone:

```bash
podman container ls -a
```

## 5. Reuse the Name

```bash
podman run -it --name firstdemo ubuntu:24.04
```

## 6. Authenticate with a Registry

Log in to Docker Hub:

```bash
podman login docker.io
```

To use JLab’s registry (codecr):

```bash
podman login codecr.jlab.org
Username: <your_cue_id>
Password: <your_personal_access_token>
```