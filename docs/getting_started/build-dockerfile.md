---
id: build-dockerfile
title: Building and Tag Containers
description: Construct simple containers and push to DockerHub or CodeCR
---

## 1. Simple Dockerfile with Ubuntu

The name Dockerfile is special to container engines.  It contains a specification of how to build layers onto an image to add user functionality.

```Dockerfile
FROM ubuntu:22.04
RUN apt-get update && apt-get install -y curl jq
```

Build it:

```bash
podman build -t my-ubuntu:v1 .
```

You can have multiple Dockerfiles in a directory, but this is uncommon.  If you do, you can target a specific Dockerfile using `-f`.  This is also useful if the Dockerfile is in a different directory than the one you're currently in.  Remember, the container and images are stored in the /scratch/$USER/.local/share/containers directory - not the current directory.  

```bash
curDir=$(pwd)
cd ..
podman build -f $curDir/Dockerfile -t my-ubuntu:v1 .
```


## 2. AlmaLinux + DNF

```Dockerfile
FROM ubuntu:24.04
RUN dnf install -y git make cmake
```

Build and tag:

```bash
podman build -t my-dev:alma9.5 .
```

## 3. Push Your Image

To Docker Hub:

```bash
podman login docker.io
podman tag my-dev:alma9.5 docker.io/<username>/my-dev:alma9.5
podman push docker.io/<username>/my-dev:alma9.5
```

To CodeCR:

```bash
podman login codecr.jlab.org
podman tag my-dev:alma9.5 codecr.jlab.org/<repo>/my-dev:alma9.5
podman push codecr.jlab.org/<repo>/my-dev:alma9.5
```

## 4. Understand Layers

Each `RUN`, `COPY`, or `ADD` line adds a layer:

```Dockerfile
RUN dnf install -y git cmake gcc-c++ make
```

This will be one layer above the base.

Use `podman history <image>` to see the differences and optimize layers.

## 5. Clean Up

After testing, feel free to delete:

```bash
podman image rm my-dev:alma9.5
```
