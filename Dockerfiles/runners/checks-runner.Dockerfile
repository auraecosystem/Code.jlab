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

    # Create non-root user
RUN useradd -ms /bin/bash runner

USER runner
WORKDIR /workspace
ENTRYPOINT ["/bin/bash"]
