# GPU Dev — CUDA 12.6.3 / Ubuntu 24.04

An amd64 CUDA development container for SSH and Zed. Includes Pi, Rust, Go, Node.js, Bun, Python/uv, C/C++ tools and BLAS. The supplied Compose file persists only `/workspace`. No preinstalled ML frameworks, host bind mounts or Docker socket.

## TrueNAS

Image: `ghcr.io/404missinglink/gpu-dev:cuda12.6.3-ubuntu24.04`. The `latest` tag remains available; the CUDA/Ubuntu tag identifies the base versions, not an immutable build.

Create a custom app using the contents of [compose.yaml](compose.yaml). Replace the PUBLIC_KEY interpolation with your SSH public key (never a private key). Connect with `ssh -p 2222 root@SERVER_IP` or use Zed's SSH remote development. Restrict port 2222 to trusted networks. Root access is inside the container only; do not run privileged or mount host files.

Run `nvidia-smi` and `nvcc --version` to verify access. Install project dependencies with `uv` or the appropriate package manager.

## Workspace and upgrades

**Before the first upgrade**, copy any work you want to keep out of the old container. Apply the updated [compose.yaml](compose.yaml) to your TrueNAS app, then restore those files under `/workspace`. Pulling the image alone does not add the volume.

Clone repositories under `/workspace` and open `/workspace/<repo>` in Zed over SSH. Run `pi` in the project directory and use `/login` to connect a provider.

The named volume keeps everything under `/workspace` across container replacements in the same Compose project. Files elsewhere, including Pi credentials and sessions under `/root/.pi`, are disposable. SSH host keys change on replacement. Verify the new fingerprint before accepting it.

For subsequent upgrades, keep the same TrueNAS app name and volume. With the Docker CLI, run `docker compose pull && docker compose up -d` from the same project. **`docker compose down -v` deletes the workspace volume.** Keep separate backups and monitor pool space.

## Build

GitHub Actions builds the image, runs `pi --version` over SSH and checks that `/workspace` survives container replacement before publishing to GHCR. Actual GPU execution requires a compatible NVIDIA host and NVIDIA Container Toolkit; hosted CI has no GPU. CUDA 12.6.3 is selected for compatibility with the known 570-series host driver. Image builds use moving toolchain tags so successive builds are not byte-for-byte reproducible; use the published digest for an immutable deployment.

CI refreshes the APT index on every build. BuildKit reuses downloaded packages across runs and applies available upgrades. To refresh the index locally, run

```sh
docker buildx build --load --pull --no-cache-filter apt-index -t gpu-dev .
```
