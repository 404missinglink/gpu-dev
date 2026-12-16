FROM rust:1-bookworm AS rust
RUN rustup component add rustfmt clippy \
    && rustfmt --version \
    && cargo clippy --version

FROM golang:1-bookworm AS go
FROM node:24-bookworm-slim AS node
FROM oven/bun:1 AS bun
FROM ghcr.io/astral-sh/uv:latest AS uv

FROM nvidia/cuda:12.6.3-devel-ubuntu24.04 AS cuda

# Refresh only the index so BuildKit retains the package archive cache.
FROM cuda AS apt-index
RUN apt-get update --error-on=any

FROM cuda
LABEL org.opencontainers.image.source="https://github.com/404missinglink/gpu-dev"
LABEL org.opencontainers.image.description="Disposable SSH GPU development environment"

RUN --mount=from=apt-index,source=/var/lib/apt/lists,target=/var/lib/apt/lists \
    --mount=type=cache,target=/var/cache/apt/archives,sharing=locked \
    <<'APT'
set -eu
export DEBIAN_FRONTEND=noninteractive
# Keep .debs in the mounted cache, then restore normal cleanup for users.
mv /etc/apt/apt.conf.d/docker-clean /tmp/docker-clean
apt-get autoclean
apt-get upgrade -y --no-install-recommends
apt-get install -y --no-install-recommends \
    openssh-server git git-lfs gh curl wget rsync \
    python3 python3-pip python3-venv build-essential clang cmake ninja-build pkg-config \
    libssl-dev libopenblas-dev liblapack-dev tmux ripgrep htop unzip
mv /tmp/docker-clean /etc/apt/apt.conf.d/docker-clean
rm -f /etc/ssh/ssh_host_*
APT

COPY --from=rust /usr/local/rustup /usr/local/rustup
COPY --from=rust /usr/local/cargo /usr/local/cargo
COPY --from=go /usr/local/go /usr/local/go
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
COPY --from=bun /usr/local/bin/bun /usr/local/bin/bun
COPY --from=uv /uv /uvx /usr/local/bin/

ENV RUSTUP_HOME=/usr/local/rustup CARGO_HOME=/usr/local/cargo
ENV PATH=/usr/local/cargo/bin:/usr/local/go/bin:/usr/local/cuda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

RUN ln -s /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -s /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
    && mkdir -p /run/sshd \
    && printf '%s\n' 'export PATH=/usr/local/cargo/bin:/usr/local/go/bin:/usr/local/cuda/bin:$PATH' 'export RUSTUP_HOME=/usr/local/rustup CARGO_HOME=/usr/local/cargo' > /etc/profile.d/dev-tools.sh \
    && printf '%s\n' 'PermitRootLogin prohibit-password' 'PasswordAuthentication no' 'KbdInteractiveAuthentication no' 'AuthenticationMethods publickey' 'AllowUsers root' 'UsePAM yes' 'X11Forwarding no' 'AllowAgentForwarding no' 'SetEnv PATH=/usr/local/cargo/bin:/usr/local/go/bin:/usr/local/cuda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin RUSTUP_HOME=/usr/local/rustup CARGO_HOME=/usr/local/cargo' > /etc/ssh/sshd_config.d/00-dev.conf

RUN npm install --global --ignore-scripts --no-audit --no-fund @earendil-works/pi-coding-agent \
    && rm -rf /root/.npm

RUN <<'INSTALL_WELCOME'
cat >> /root/.bashrc <<'COHESIS_WELCOME'

# Cohesis interactive terminal welcome. Keep remote commands quiet.
if [[ $- == *i* && -t 1 ]]; then
    printf '\n'
    cat <<'COHESIS_MARK'
                                           ▄▄▄████████
                                     ▄▄▄██████████████
                                ▄▄█████████████████████
                          ▄▄▄██████████████████████████
                      ▄▄███████████████████████████████
                   ▄████████████████████████▀▀▀▀▀   ▄▄█
               ▄▄███████████████████▀▀▀▀   ▄▄▄▄█████████
           ▄▄████████████████▀▀▀   ▄▄▄▄█████████████████
        ▄█████████████▀▀▀▀  ▄▄▄█████████████████▀▀▀▀▀▀▀██▄
       ▄█████▀▀▀▀▀   ▄▄▄▄███████████████▀▀▀▀   ▄▄▄▄█████████
      ▄█▀   ▄▄▄▄▄███████████████▀▀▀▀   ▄▄▄▄██████████████████
     ▄████████████████████▀▀▀  ▄▄▄▄██████████████████████████▄
    ▄█████████████▀▀▀▀   ▄▄▄██████████████████████████████████
  ▄█████▀▀▀▀▀   ▄▄▄▄▄██████████████████████████████████████████
 ▄█▀  ▄▄▄▄▄█████████████████████████████████████████████████████
█████████████████████████████████▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀

                          Cohesis Inc.

COHESIS_MARK
fi
COHESIS_WELCOME
INSTALL_WELCOME

COPY --chmod=755 entrypoint.sh /usr/local/bin/start-dev
WORKDIR /root
EXPOSE 22
CMD ["/usr/local/bin/start-dev"]
