#!/bin/sh
# Install Git, Nushell and the profile on macOS or Linux. Safe to run again.
#
# curl -fsSL https://raw.githubusercontent.com/Bluzzi/nushell-profile/main/install/install.sh | sh
#
# NUSHELL_PROFILE_REPO and NUSHELL_PROFILE_BRANCH install the profile from elsewhere.
set -eu

repo=${NUSHELL_PROFILE_REPO:-https://github.com/Bluzzi/nushell-profile.git}
branch=${NUSHELL_PROFILE_BRANCH:-main}
release=https://github.com/nushell/nushell/releases/latest/download
bin_dir=$HOME/.local/bin
temp=

fail() {
  printf 'Error: %s\n' "$1" >&2
  exit 1
}

step() {
  printf '\n==> %s\n' "$1"
}

has() {
  command -v "$1" >/dev/null 2>&1
}

as_root() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  else
    has sudo || fail "sudo is required to run: $*"
    sudo "$@"
  fi
}

# Install packages with the package manager of the Linux distribution.
install_packages() {
  if has apt-get; then
    as_root apt-get update </dev/null
    as_root apt-get install -y "$@" </dev/null
  elif has dnf; then
    as_root dnf install -y "$@" </dev/null
  elif has apk; then
    as_root apk add --update-cache "$@" </dev/null
  elif has pacman; then
    as_root pacman -S --needed --noconfirm "$@" </dev/null
  elif has zypper; then
    as_root zypper install -y "$@" </dev/null
  else
    fail "no supported package manager: install $* and run this script again"
  fi
}

install_linux_requirements() {
  missing=
  has git || missing="$missing git"
  has curl || has wget || missing="$missing curl"
  has tar || missing="$missing tar"
  has gzip || missing="$missing gzip"
  [ -z "$missing" ] && return
  step "Installing$missing"
  # shellcheck disable=SC2086 # One word per package.
  install_packages ca-certificates $missing
}

install_macos_git() {
  # Keep any Git already there. Without the developer tools, /usr/bin/git is not
  # one: it only asks to install them.
  if has git && { [ "$(command -v git)" != /usr/bin/git ] || xcode-select -p >/dev/null 2>&1; }; then
    return
  fi
  if has brew; then
    step 'Installing Git'
    brew install git </dev/null
  else
    xcode-select --install || true
    fail 'finish installing the command line developer tools, then run this script again'
  fi
}

fetch() {
  if has curl; then
    curl -fsSL "$1" -o "$2"
  else
    wget -q "$1" -O "$2"
  fi
}

# Try up to three times, as update-profile does: GitHub releases have answered a
# passing HTTP 618 error (see the retry command in commands/update-profile.nu).
# "curl --retry" does not retry that status.
download() {
  for delay in 2 4; do
    fetch "$@" && return
    sleep "$delay"
  done
  fetch "$@"
}

sha256() {
  if has sha256sum; then
    sha256sum "$1"
  else
    shasum -a 256 "$1"
  fi | cut -d ' ' -f 1
}

# The part of the release archive names that matches this machine.
target() {
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) echo x86_64-unknown-linux-musl ;;
    Linux-aarch64 | Linux-arm64) echo aarch64-unknown-linux-musl ;;
    Linux-armv7l) echo armv7-unknown-linux-musleabihf ;;
    Darwin-x86_64) echo x86_64-apple-darwin ;;
    Darwin-arm64) echo aarch64-apple-darwin ;;
    *) fail "no Nushell binary for $(uname -s) $(uname -m)" ;;
  esac
}

# Download the latest Nushell release into ~/.local/bin, after verifying its checksum.
# The command update-profile does the same to update it.
install_binary() {
  suffix="-$(target).tar.gz"
  download "$release/SHA256SUMS" "$temp/SHA256SUMS"
  line=$(grep -- "$suffix\$" "$temp/SHA256SUMS") || fail "no Nushell release for $suffix"
  expected=${line%% *}
  archive=${line##* }
  download "$release/$archive" "$temp/$archive"
  [ "$(sha256 "$temp/$archive")" = "$expected" ] || fail "checksum mismatch for $archive"
  tar -xzf "$temp/$archive" -C "$temp"
  mkdir -p "$bin_dir"
  cp "$temp/${archive%.tar.gz}"/nu* "$bin_dir/"
}

# Make ~/.local/bin available to the next shells.
add_to_path() {
  case ":$PATH:" in
    *":$bin_dir:"*) return ;;
  esac
  files=$HOME/.profile
  [ "$(uname -s)" = Darwin ] && files="$files $HOME/.zprofile"
  # Bash ignores .profile when this file exists.
  [ -f "$HOME/.bash_profile" ] && files="$files $HOME/.bash_profile"
  for file in $files; do
    # shellcheck disable=SC2016 # Expanded by the shell that reads the file.
    line='export PATH="$HOME/.local/bin:$PATH"'
    grep -qsxF "$line" "$file" || printf '\n%s\n' "$line" >>"$file"
  done
  PATH=$bin_dir:$PATH
  new_path=yes
}

main() {
  temp=$(mktemp -d)
  trap 'rm -rf "$temp"' EXIT
  new_path=

  case "$(uname -s)" in
    Linux) install_linux_requirements ;;
    Darwin) install_macos_git ;;
    *) fail "unsupported system: $(uname -s). On Windows, use install.ps1" ;;
  esac

  # A previous run may have installed Nushell in a directory not yet on the PATH.
  if ! has nu && [ -x "$bin_dir/nu" ]; then
    add_to_path
  fi
  if ! has nu; then
    step 'Installing Nushell'
    if has brew; then
      brew install nushell </dev/null
    else
      install_binary
      add_to_path
    fi
  fi

  step 'Installing the profile'
  git clone --quiet --depth 1 --branch "$branch" "$repo" "$temp/profile"
  nu --no-config-file "$temp/profile/install/install.nu" "$repo" "$branch"

  step 'Done'
  if [ -n "$new_path" ]; then
    echo 'Open a new terminal, then run: nu'
  else
    echo 'Run: nu'
  fi
}

# Called last, so a partially downloaded script runs nothing.
main
