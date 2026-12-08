#!/usr/bin/env bash
# Copyright 2026 Wolfgang Preier and the Seda Authors
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

export PATH="$HOME/.cargo/bin:$PATH"
cd /usr/local/src/seda

git pull --ff-only
cargo build --locked --release
sudo ./target/release/seda --config /etc/seda/seda.toml --validate
sudo install -o root -g root -m 0755 target/release/seda /usr/local/bin/seda

unit_source=deploy/seda.service
unit_target=/etc/systemd/system/seda.service
sudo install -o root -g root -m 0644 "$unit_source" "$unit_target"
sudo systemctl daemon-reload

sudo systemctl restart seda
/usr/local/bin/seda --version
sudo systemctl status seda --no-pager
