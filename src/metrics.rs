// Copyright 2026 Wolfgang Preier and the Seda Authors
// SPDX-License-Identifier: Apache-2.0

//! Coarse, per-site Prometheus metrics and the dedicated scrape endpoint.

use std::io::{self, Read, Write};
use std::net::{Shutdown, TcpListener};
use std::sync::Arc;
use std::thread;

use prometheus::{Encoder, IntCounterVec, IntGaugeVec, Opts, Registry, TextEncoder};
use tracing::{info, warn};

/// Metrics shared by all site workers and the scrape listener.
#[derive(Clone)]
pub struct Metrics {
    inner: Arc<MetricsInner>,
}

struct MetricsInner {
    registry: Registry,
    requests: IntCounterVec,
    not_found: IntCounterVec,
    response_bytes: IntCounterVec,
    connections: IntCounterVec,
    active_connections: IntGaugeVec,
}

impl Metrics {
    pub fn new() -> Result<Self, prometheus::Error> {
        let registry = Registry::new();
        let requests = IntCounterVec::new(
            Opts::new(
                "seda_http_requests_total",
                "HTTP responses by site and status",
            ),
            &["site", "status"],
        )?;
        let not_found = IntCounterVec::new(
            Opts::new("seda_http_not_found_total", "HTTP 404 responses by site"),
            &["site"],
        )?;
        let response_bytes = IntCounterVec::new(
            Opts::new(
                "seda_http_response_bytes_total",
                "HTTP response body bytes sent by site",
            ),
            &["site"],
        )?;
        let connections = IntCounterVec::new(
            Opts::new("seda_connections_total", "Accepted TCP connections by site"),
            &["site"],
        )?;
        let active_connections = IntGaugeVec::new(
            Opts::new("seda_active_connections", "Active TCP connections by site"),
            &["site"],
        )?;
        registry.register(Box::new(requests.clone()))?;
        registry.register(Box::new(not_found.clone()))?;
        registry.register(Box::new(response_bytes.clone()))?;
        registry.register(Box::new(connections.clone()))?;
        registry.register(Box::new(active_connections.clone()))?;
        Ok(Self {
            inner: Arc::new(MetricsInner {
                registry,
                requests,
                not_found,
                response_bytes,
                connections,
                active_connections,
            }),
        })
    }

    pub fn connection_opened(&self, site: &str) {
        self.inner.connections.with_label_values(&[site]).inc();
        self.inner
            .active_connections
            .with_label_values(&[site])
            .inc();
    }

    pub fn connection_closed(&self, site: &str) {
        self.inner
            .active_connections
            .with_label_values(&[site])
            .dec();
    }

    pub fn response(&self, site: &str, status: u16, bytes: usize) {
        let status = status.to_string();
        self.inner
            .requests
            .with_label_values(&[site, &status])
            .inc();
        if status == "404" {
            self.inner.not_found.with_label_values(&[site]).inc();
        }
        self.inner
            .response_bytes
            .with_label_values(&[site])
            .inc_by(bytes as u64);
    }

    fn encode(&self) -> Result<Vec<u8>, prometheus::Error> {
        let mut output = Vec::new();
        TextEncoder::new().encode(&self.inner.registry.gather(), &mut output)?;
        Ok(output)
    }
}

/// Serve `/metrics` on an already-bound dedicated listener.
pub fn serve(listener: TcpListener, metrics: Metrics) -> io::Result<()> {
    info!(listen = %listener.local_addr()?, "Prometheus metrics listening");
    for accepted in listener.incoming() {
        match accepted {
            Ok(mut stream) => {
                let metrics = metrics.clone();
                thread::spawn(move || {
                    let mut request = [0_u8; 4096];
                    let read = stream.read(&mut request).unwrap_or(0);
                    let is_metrics = request[..read].starts_with(b"GET /metrics HTTP/1.");
                    let (status, reason, content_type, body) = if is_metrics {
                        match metrics.encode() {
                            Ok(body) => {
                                (200, "OK", "text/plain; version=0.0.4; charset=utf-8", body)
                            }
                            Err(error) => {
                                warn!(%error, "failed to encode Prometheus metrics");
                                (
                                    500,
                                    "Internal Server Error",
                                    "text/plain; charset=utf-8",
                                    b"metrics encoding failed\n".to_vec(),
                                )
                            }
                        }
                    } else {
                        (
                            404,
                            "Not Found",
                            "text/plain; charset=utf-8",
                            b"not found\n".to_vec(),
                        )
                    };
                    let _ = write!(
                        stream,
                        "HTTP/1.1 {status} {reason}\r\nContent-Type: {content_type}\r\nContent-Length: {}\r\nConnection: close\r\n\r\n",
                        body.len()
                    );
                    let _ = stream.write_all(&body);
                    let _ = stream.flush();
                    let _ = stream.shutdown(Shutdown::Both);
                });
            }
            Err(error) if error.kind() == io::ErrorKind::Interrupted => continue,
            Err(error) => return Err(error),
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::net::TcpStream;

    #[test]
    fn endpoint_exposes_metrics_on_loopback() {
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let address = listener.local_addr().unwrap();
        let metrics = Metrics::new().unwrap();
        metrics.response("site1", 404, 9);
        thread::spawn(move || serve(listener, metrics).unwrap());

        let mut stream = TcpStream::connect(address).unwrap();
        stream
            .write_all(b"GET /metrics HTTP/1.1\r\nHost: localhost\r\n\r\n")
            .unwrap();
        let mut response = Vec::new();
        stream.read_to_end(&mut response).unwrap();
        let text = String::from_utf8(response).unwrap();
        assert!(text.starts_with("HTTP/1.1 200 OK\r\n"));
        assert!(text.contains("seda_http_requests_total{site=\"site1\",status=\"404\"} 1"));
        assert!(text.contains("seda_http_not_found_total{site=\"site1\"} 1"));
    }
}
