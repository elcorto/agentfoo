# latest slim Debian stable base image
FROM node:26-slim

ARG DEBIAN_FRONTEND=noninteractive

# default /home/$USER during build and at runtime
USER root

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked <<EOF

    # --mount=type=cache will cache deb files and package metadata on the host
    # (via podman's buildah: /var/tmp/buildah-cache-$(id -u)). But Debian base
    # images clear that cache by default since they assume people don't use
    # caching. Disable that.
    #
    #   $ podman run --rm node:26-slim cat /etc/apt/apt.conf.d/docker-clean
    #   [... useful comments ...]
    #   DPkg::Post-Invoke { "rm -f /var/cache/apt/archives/*.deb /var/cache/apt/archives/partial/*.deb /var/cache/apt/*.bin || true"; };
    #   APT::Update::Post-Invoke { "rm -f /var/cache/apt/archives/*.deb /var/cache/apt/archives/partial/*.deb /var/cache/apt/*.bin || true"; };
    #
    #   Dir::Cache::pkgcache "";
    #   Dir::Cache::srcpkgcache "";
    rm -f /etc/apt/apt.conf.d/docker-clean
    echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/docker-keep-cache

    apt-get update
    apt-get install -y --no-install-recommends --no-install-suggests \
    bash \
    ca-certificates \
    curl \
    fd-find \
    file \
    gh \
    ghostscript \
    git \
    imagemagick \
    jq \
    less \
    pandoc \
    patch \
    poppler-utils \
    python3 \
    python3-matplotlib \
    python3-pandas \
    python3-pillow \
    python3-pip \
    python3-pymupdf \
    python3-venv \
    ripgrep \
    shellcheck \
    sqlite3 \
    tree \
    unzip \
    wget \
    xz-utils \
    yq \
    zip

    # Debian renames fd -> fdfind. Link so that pi finds `fd`.
    ln -s /usr/bin/fdfind /usr/bin/fd
EOF

# --user: same as PYTHONUSERBASE=~/.local, install executables into
# ~/.local/bin, Python stuff into ~/.local/lib/pythonX.Y/site-packages/
RUN --mount=type=cache,target=/root/.cache/pip \
    pip install \
        --break-system-packages \
        --root-user-action ignore \
        --user \
        "uv==0.13.10" \
        "ruff==0.17.6" \
        "ty==0.0.112"

RUN --mount=type=cache,target=/root/.npm \
    npm install -g --ignore-scripts @earendil-works/pi-coding-agent@1.7.0

RUN <<EOF
    cat >> /etc/bash.bashrc <<CATEOF
alias ll="ls -l"
alias ..="cd .."

# Of course pi doesn't have shell completions and yes someome else had to
# vibecode that :face_palm:
$(npx --yes pi-completion@0.84.2-post1 bash)
CATEOF
EOF

# `gh` needs a logged in user to work. We use a fine-grained PAT with read-only
# perms.
#
# env=... works with docker, not with podman
##RUN --mount=type=secret,id=GH_CLI_RO,env=GH_CLI_RO <<EOF
##    gh auth login --with-token <<< $GH_CLI_RO
##EOF
RUN --mount=type=secret,id=GH_CLI_RO <<EOF
    gh auth login --with-token < /run/secrets/GH_CLI_RO
EOF

# `pi install` installs into [container] ~/.pi/agent/{git,npm} --> [host]
# ~/.pi-container/agent/{...} which persists them to disk.
#
# Since we mount ~/.pi/agent as a volume at runtime, this stuff needs to be
# installed at runtime and can't be part of the image. But the install is
# more-or-less a one-time thing, so that's ok. Run this script once from within
# then container. After that use `pi update --extensions`.
#
# pi checks for updates at every start and displays update info, which
# is what we want. We don't pin versios treat them all as "latest". In the
# install-with-cache layers above we need to pin, else the layer cache is used
# after the initial build and updates are never checked for since the commands
# are not executed. Only changing the versions will trigger.
#
# Fun docker note: when EOF is quoted like below as 'EOF', then the here
# document does *not* do shell expansion (where the Dockerfile behaves like a
# shell script, e.g. ARG foo=value -> $foo -> value). So `$src` stays `$src`.
COPY --chmod=755 <<'EOF' /root/.local/bin/pi-install-extensions.sh
#!/usr/bin/env bash

pi install git:github.com/DietrichGebert/ponytail
pi install npm:pi-web-access
##pi install npm:pi-subagents
pi install npm:pi-lsp

# Copy some extensions from pi's examples
src=/usr/local/lib/node_modules/@earendil-works/pi-coding-agent
mkdir -p ~/.pi/agent/extensions
cp -r $src/examples/extensions/plan-mode ~/.pi/agent/extensions/
cp $src/examples/extensions/questionnaire.ts ~/.pi/agent/extensions/
EOF

ENV PATH=$PATH:/root/.local/bin

# Default fallback. Override with -w/--workdir
WORKDIR /workspace

##ENTRYPOINT ["pi"]
ENTRYPOINT ["bash"]
