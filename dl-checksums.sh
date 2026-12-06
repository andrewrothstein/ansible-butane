#!/usr/bin/env sh
set -e
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

# butane was merged into the ignition repo; butane <= 0.29.0 was released from
# coreos/butane, butane >= 2.27.0 is released from coreos/ignition
# https://github.com/coreos/butane/releases/download/v0.13.1/butane-x86_64-unknown-linux-gnu
# https://github.com/coreos/ignition/releases/download/v2.28.0/butane-x86_64-unknown-linux-gnu

mirror()
{
    case "$1" in
        0.*|1.*) echo "https://github.com/coreos/butane/releases/download" ;;
        *) echo "https://github.com/coreos/ignition/releases/download" ;;
    esac
}

dl()
{
    ver=$1
    arch=$2
    os=$3
    dotexe=${4:-}
    platform="${arch}-${os}"
    lfile="$DIR/butane-${ver}-${platform}${dotexe}"
    url="$(mirror "$ver")/v${ver}/butane-${platform}${dotexe}"
    if ! curl -fsSL --proto '=https' --tlsv1.2 -o "$lfile" "$url"; then
        echo "ERROR: failed to download $url" >&2
        exit 1
    fi
    sum=$(sha256sum "$lfile" | awk '{print $1}')
    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "ERROR: bad sha256 for $url: '$sum'" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver ()
{
    ver=$1
    printf "  '%s':\n" "$ver"
    dl "$ver" aarch64 apple-darwin
    dl "$ver" aarch64 unknown-linux-gnu
    dl "$ver" ppc64le unknown-linux-gnu
    dl "$ver" s390x unknown-linux-gnu
    dl "$ver" x86_64 apple-darwin
    dl "$ver" x86_64 pc-windows-gnu .exe
    dl "$ver" x86_64 unknown-linux-gnu
}

for v in "${@:-2.28.0}"; do
    dl_ver "$v"
done
