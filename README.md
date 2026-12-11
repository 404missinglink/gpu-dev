# GPU Dev

Disposable amd64 Ubuntu 24.04 CUDA 12.6.3 development container for SSH and Zed. Includes Rust, Go, Node.js, Bun, Python/uv, C/C++ tools and BLAS. No preinstalled ML frameworks, host mounts, Docker socket or persistent volumes.

## TrueNAS

Create a custom app using the contents of [compose.yaml](compose.yaml). Replace the PUBLIC_KEY interpolation with your SSH public key (never a private key). Connect with `ssh -p 2222 root@SERVER_IP` or use Zed's SSH remote development. Restrict port 2222 to trusted networks. Root access is inside the container only; do not run privileged or mount host files.

Run `nvidia-smi` and `nvcc --version` to verify access. Install project dependencies with `uv` or the appropriate package manager.

Deleting and recreating the container removes all repositories, datasets, checkpoints, and installed dependencies. Restarting alone does not reset it. Base image layers and build cache may remain. SSH host keys change on recreation: verify the new fingerprint before accepting it. No writable-layer disk quota is configured; monitor available pool space.

## Build

GitHub Actions builds, runs toolchain and SSH smoke tests, scans the image and publishes to GHCR. Actual GPU execution requires a compatible NVIDIA host and NVIDIA Container Toolkit; hosted CI has no GPU. CUDA 12.6.3 is selected for compatibility with the known 570-series host driver. Image builds use moving toolchain tags so successive builds are not byte-for-byte reproducible; use the published digest for an immutable deployment.

`docker build --pull -t gpu-dev .`
