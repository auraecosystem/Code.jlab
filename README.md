# JLab Base Container for Batch Jobs and Scientific Computing

This project provides a set of base containers for batch job execution on the Slurm system at Jefferson Lab and integration with the Open Science Grid (OSG). Containers are built for multiple versions of **AlmaLinux** and include tools essential for scientific computing like **GCC**, **CMake**, and **CERN ROOT**, with **CVMFS** support.

## Base Container Overview

- Built for **AlmaLinux** versions: `9.3`, `9.4`, `9.5`, and `latest` (currently `9.5`)
- Optimized for:
  - Slurm batch system at JLab
  - Open Science Grid (OSG) compatibility
- Downstream containers:
  - Python 3.9, 3.10, 3.11 with development tools
  - C++ development environment (GCC, CMake, etc.)
- Includes CERN ROOT build tools and CVMFS support

## Repository Structure

```text
/
├── Dockerfiles/
│   ├── alma9.3/
│   ├── alma9.4/
│   ├── alma9.5/
├── .gitlab-ci.yml
├── examples/
│   ├── docker-win-wsl2.md
│   ├── docker-macos.md
│   └── build-user-container.md
├── mirror-locks
│   └── images.lock
├── README.md
