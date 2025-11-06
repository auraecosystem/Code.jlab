FROM docker.io/almalinux:9.6

# --- Install JLab CA first, so dnf can talk TLS safely ---
RUN curl -fsSL http://pki.jlab.org/JLabCA.crt \
      -o /etc/pki/ca-trust/source/anchors/JLabCA.crt && \
    update-ca-trust

# --- Now it's safe to hit AlmaLinux mirrors over HTTPS ---
RUN dnf -y clean all && \
    dnf -y makecache && \
    dnf -y install \
        skopeo \
        git \
        jq \
        bash \
    && dnf -y clean all && rm -rf /var/cache/dnf

# --- Install latest yq (Go version by Mike Farah) ---
# You can pin a version; e.g., v4.44.3 as of Nov 2025
ARG YQ_VERSION=v4.44.3
RUN curl -fsSL "https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/yq_linux_amd64" \
      -o /usr/local/bin/yq && \
    chmod +x /usr/local/bin/yq && \
    yq --version

WORKDIR /workspace
ENTRYPOINT ["/bin/bash"]
