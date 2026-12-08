// Copyright 2026 Wolfgang Preier and the Seda Authors
// SPDX-License-Identifier: Apache-2.0

//! Inbound connection preamble handling.

mod proxy_protocol;
mod server;

pub use proxy_protocol::{probe, ProbeResult, ProxyMode, ProxyProtocolError};
pub use server::{serve, serve_with_metrics};
