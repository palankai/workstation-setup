# The same servers as the Brewfile's; Ubuntu has no packages for them. Terraform's is in HashiCorp's repository.
apt_install_from hashicorp hashicorp-archive-keyring.gpg \
    https://apt.releases.hashicorp.com/gpg \
    "https://apt.releases.hashicorp.com $(. /etc/os-release; echo $VERSION_CODENAME) main" \
    terraform-ls

# From npm, into ~/.local/bin
npm install --global --prefix "$HOME/.local" --no-fund --no-audit --loglevel=error \
    pyright yaml-language-server typescript typescript-language-server @tailwindcss/language-server

# The rest are downloads from their GitHub releases, only when there's a newer one
servers="$HOME/.local/share/language-servers"
arch="$(dpkg --print-architecture)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$servers" "$HOME/.local/bin"

installed() {  # name, version
    if [ "$(cat "$servers/$1.version" 2>/dev/null)" = "$2" ]; then echo "$1 $2: nochange"; else return 1; fi
}

tag="$(github_latest wader/jq-lsp)"
if ! installed jq-lsp "$tag"; then
    curl -fsSL "https://github.com/wader/jq-lsp/releases/download/$tag/jq-lsp_${tag#v}_linux_$arch.tar.gz" | tar -xz -C "$work"
    install -m 755 "$work/jq-lsp" "$HOME/.local/bin/jq-lsp"
    echo "$tag" > "$servers/jq-lsp.version"
    echo "jq-lsp $tag: installed"
fi

tag="$(github_latest docker/docker-language-server)"
if ! installed docker-language-server "$tag"; then
    curl -fsSL "https://github.com/docker/docker-language-server/releases/download/$tag/docker-language-server-linux-$arch-$tag" -o "$work/docker-language-server"
    install -m 755 "$work/docker-language-server" "$HOME/.local/bin/docker-language-server"
    echo "$tag" > "$servers/docker-language-server.version"
    echo "docker-language-server $tag: installed"
fi

tag="$(github_latest Kotlin/kotlin-lsp)"
version="${tag##*v}"
if ! installed kotlin-lsp "$version"; then
    file="kotlin-server-$version$([ "$arch" = arm64 ] && echo -aarch64 || true).tar.gz"
    url="https://download.jetbrains.com/language-server/kotlin-server/$version/$file"
    curl -fsSL "$url" -o "$work/$file"
    curl -fsSL "$url.sha256" -o "$work/$file.sha256"
    (cd "$work" && sha256sum --check --quiet "$file.sha256")
    rm -rf "$servers/kotlin-lsp"
    mkdir "$servers/kotlin-lsp"
    tar -xzf "$work/$file" -C "$servers/kotlin-lsp" --strip-components=1
    printf '#!/bin/sh\nexec "%s" "$@"\n' "$servers/kotlin-lsp/bin/intellij-server" > "$work/kotlin-lsp"
    install -m 755 "$work/kotlin-lsp" "$HOME/.local/bin/kotlin-lsp"
    echo "$version" > "$servers/kotlin-lsp.version"
    echo "kotlin-lsp $version: installed"
fi
