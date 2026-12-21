#!/bin/bash

# Git provisioning. ~/.gitconfig is a symlink into the dotfiles clone (see
# config/dotfiles.manifest) and already carries the shared values (user
# identity, http.postBuffer, pack.window, pull.rebase, init.defaultBranch
# master) plus an include of ~/.gitconfig.local — so every write here targets
# ~/.gitconfig.local with `git config -f`. A `git config --global` write
# would follow the include chain into the tracked file and dirty the clone.

local_config="$HOME/.gitconfig.local"
touch "$local_config"

# libsecret credential helper, built by install (Kali path); fall back to
# `store` only when no helper is configured at all.
credential_helper="/usr/share/doc/git/contrib/credential/libsecret/git-credential-libsecret"
if [[ -x "$credential_helper" ]]; then
    git config -f "$local_config" credential.helper "$credential_helper"
elif ! git config --global credential.helper >/dev/null 2>&1; then
    git config -f "$local_config" credential.helper store
fi

# Legacy gh credential overrides are superseded by the libsecret helper;
# --unset-all is guarded so a missing key is not fatal.
git config -f "$local_config" --unset-all credential.https://github.com.helper 2>/dev/null || true
git config -f "$local_config" --unset-all credential.https://gist.github.com.helper 2>/dev/null || true

# Shared Git pre-commit hook (symlinked by config/dotfiles.sh)
if ! git config --global core.hooksPath >/dev/null 2>&1; then
    git config -f "$local_config" core.hooksPath "$HOME/.config/githooks"
fi

# Signing key: write a placeholder only when none is configured, then enable
# signed commits only if GPG clearsigning actually succeeds with that key.
if ! git config --global user.signingkey >/dev/null 2>&1; then
    git config -f "$local_config" user.signingkey "$(git config --global user.email || true)"
fi
signing_key="$(git config --global user.signingkey 2>/dev/null || true)"
if [[ -n "$signing_key" ]] && printf 'test\n' | gpg --clearsign --local-user "$signing_key" >/dev/null 2>&1; then
    git config -f "$local_config" commit.gpgsign true
fi
