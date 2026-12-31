FROM golang AS go-build
ARG debian_version=bookworm
ARG TARGETPLATFORM

COPY go.mod go.mod
COPY go.sum go.sum
COPY nestor nestor

ARG uid=1000
ARG gid=1000
ARG go_pkg=/home/debian/go/pkg
ARG go_cache=/home/debian/.cache/go-build
ENV GOMODCACHE=${go_pkg}/mod
ENV GOCACHE=${go_cache}
ENV GOBIN=/home/debian/go/bin
ENV CGO_ENABLED=0

RUN --mount=type=cache,id=vegito-debian-${TARGETPLATFORM}-${debian_version}-root-go-pkg,target=${go_pkg},sharing=locked,uid=${uid},gid=${gid} \
    --mount=type=cache,id=vegito-debian-${TARGETPLATFORM}-${debian_version}-root-go-build,target=${go_cache},sharing=locked,uid=${uid},gid=${gid} \
    cd nestor && go install -v .

RUN --mount=type=secret,id=github_netrc,target=/run/secrets/.netrc,uid=${uid},gid=${gid},required=true \
    --mount=type=cache,id=vegito-debian-${TARGETPLATFORM}-${debian_version}-root-go-pkg,target=${go_pkg},sharing=locked,uid=${uid},gid=${gid} \
    --mount=type=cache,id=vegito-debian-${TARGETPLATFORM}-${debian_version}-root-go-build,target=${go_cache},sharing=locked,uid=${uid},gid=${gid} \
    export HOME=/run/secrets GOPRIVATE=github.com/vegito-app/* && \
    go install github.com/vegito-app/github-app@e1b63c9115f7b54ac95689d23b3ebebab58f72c2 && \
    go install github.com/vegito-app/vault-issuer@9244c7ffec360f9dd0ba9f461421299e0d7e604a

FROM debian AS nestor-runtime
ARG debian_version=bookworm
ARG TARGETPLATFORM

USER root

# 👤 Create non root user
ARG non_root_user=nestor
ARG uid=1000
ARG gid=1000

# 👤 Rename non root user
RUN usermod -l ${non_root_user} ${NON_ROOT_USER} \
    && groupmod -n ${non_root_user} ${NON_ROOT_USER} \
    && \
    echo "${non_root_user}:${non_root_user}" | chpasswd && \
    adduser ${non_root_user} sudo && \
    echo "${non_root_user} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${non_root_user} && \
    chmod 0440 /etc/sudoers.d/${non_root_user}

USER ${non_root_user}

ENV NON_ROOT_USER=${non_root_user}

# Build once in the shared runtime, before copying frequently changing scripts.
# Some base images provision Hermes only at first boot.
ARG NESTOR_PREBUILD_WEBAPP=true
RUN set -eu; \
    agent="${HERMES_WEBUI_AGENT_DIR:-$HOME/hermes}"; \
    export PATH="$agent/.venv/bin:$HOME/.local/bin:$PATH"; \
    if [ "$NESTOR_PREBUILD_WEBAPP" = true ] && command -v hermes >/dev/null 2>&1; then \
        build_home=$(mktemp -d); trap 'rm -rf "$build_home"' EXIT; \
        HERMES_HOME="$build_home" hermes webapp --build-only; \
        test -s "${HERMES_WEBAPP_DIST:-$agent/apps/desktop/dist-webapp}/index.html"; \
    else \
        echo "Hermes Webapp deferred to startup (disabled or CLI unavailable)"; \
    fi

COPY --chown=${uid}:${gid} container-entrypoint.sh /usr/local/bin/nestor-entrypoint.sh
RUN chmod +x /usr/local/bin/nestor-entrypoint.sh 

COPY --chown=${uid}:${gid} container-agent-start.sh /usr/local/bin/nestor-agent-start.sh
COPY --chown=${uid}:${gid} desktop/t3-autostart.sh /usr/local/bin/nestor-t3-autostart
RUN chmod +x /usr/local/bin/nestor-agent-start.sh /usr/local/bin/nestor-t3-autostart

COPY --chown=${uid}:${gid} container-install.sh /usr/local/bin/nestor-container-install.sh
RUN chmod +x /usr/local/bin/nestor-container-install.sh

COPY --chown=${uid}:${gid} container-capabilities-detect.sh /usr/local/bin/nestor-container-capabilities-detect.sh
RUN chmod +x /usr/local/bin/nestor-container-capabilities-detect.sh

COPY --chown=${uid}:${gid} container-webapp-auth.sh /usr/local/bin/nestor-webapp-auth.sh
RUN chmod +x /usr/local/bin/nestor-webapp-auth.sh

COPY --chown=${uid}:${gid} container-healthcheck.sh /usr/local/bin/nestor-container-healthcheck.sh
RUN chmod +x /usr/local/bin/nestor-container-healthcheck.sh

COPY --from=go-build /home/debian/go/bin/nestor /usr/local/bin/ai-nestor
COPY --from=go-build /home/debian/go/bin/github-app /usr/local/bin/nestor-github
COPY --from=go-build /home/debian/go/bin/vault-issuer /usr/local/bin/nestor-vault

ENTRYPOINT ["tini", "--", "nestor-entrypoint.sh"]
CMD ["nestor-agent-start.sh"]

WORKDIR /home/debian

HEALTHCHECK CMD /usr/local/bin/nestor-container-healthcheck.sh
WORKDIR /workspaces/ai

# Private lab image only. Never copy the desktop state or package cache.
FROM nestor-runtime AS nestor-desktop
USER root
RUN --network=none --mount=type=bind,from=desktop-debs,target=/mnt/debs \
    --mount=type=bind,source=desktop/packages.sha256,target=/tmp/desktop.sha256 \
    set -eu; cd /mnt/debs; \
    test "$(dpkg --print-architecture)" = amd64; \
    sha256sum --strict -c /tmp/desktop.sha256; \
    set --; \
    while read -r hash file; do \
        case "$file" in ""|*/*|*[!A-Za-z0-9._+-]*) exit 1 ;; esac; \
        set -- "$@" "/mnt/debs/$file"; \
    done < /tmp/desktop.sha256; \
    DEBIAN_FRONTEND=noninteractive dpkg --install "$@"; \
    apt-get check; \
    for app in chatgpt t3code; do \
        test "$(dpkg-query -W -f='${Status}' "$app")" = 'install ok installed'; \
    done

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    gnupg \
    && mkdir -p -m 755 /etc/apt/keyrings \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
        | tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null \
    && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
        | tee /etc/apt/sources.list.d/github-cli.list > /dev/null \
    && apt-get update \
    && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/*

USER ${non_root_user}

FROM nestor-runtime AS nestor

