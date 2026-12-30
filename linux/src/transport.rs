//! QUIC transport (UDP 7678, ALPN "echo", mTLS P-256) and Echo admission/pairing handshake.

use crate::files::Heard;
use crate::identity::{Identity, KeyHash, pairing_code, pairing_commitment};
use crate::wire::{
    ControlMessage, FileMessage, HEADER_SIZE, InputMessage, Lane, VideoFrame, ViewerKind,
    WireError, decode_header,
};
use anyhow::{Context, Result, bail};
use quinn::{ClientConfig, Connection, Endpoint, RecvStream, SendStream, TransportConfig, VarInt};
use rand::RngCore;
use rustls::client::danger::{HandshakeSignatureValid, ServerCertVerified, ServerCertVerifier};
use rustls::pki_types::{CertificateDer, PrivateKeyDer, PrivatePkcs8KeyDer, ServerName, UnixTime};
use rustls::server::danger::{ClientCertVerified, ClientCertVerifier};
use rustls::{DigitallySignedStruct, DistinguishedName, Error as TlsError, SignatureScheme};
use std::io;
use std::net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr, ToSocketAddrs};
use std::sync::{Arc, Mutex};
use std::time::Duration;
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt};

pub const ECHO_PORT: u16 = 7678;
pub const ECHO_ALPN: &[u8] = b"echo";
pub const UNPAIRED_MAX_BODY: usize = 1024;
/// How long a stream for files has to open: `LinkParameters.sideLimit`.
const SIDE_LIMIT: Duration = Duration::from_secs(2);

/// Verifies the Mac's self-signed P-256 certificate by checking its X9.63 public-key SHA-256 hash
/// and cryptographic TLS handshake signature, matching `LinkParameters.swift`.
#[derive(Debug)]
struct EchoServerCertVerifier {
    expected_key: Option<KeyHash>,
    observed_key: Arc<Mutex<Option<KeyHash>>>,
    provider: Arc<rustls::crypto::CryptoProvider>,
}

impl ServerCertVerifier for EchoServerCertVerifier {
    fn verify_server_cert(
        &self,
        end_entity: &CertificateDer<'_>,
        _intermediates: &[CertificateDer<'_>],
        _server_name: &ServerName<'_>,
        _ocsp_response: &[u8],
        _now: UnixTime,
    ) -> std::result::Result<ServerCertVerified, TlsError> {
        let key = KeyHash::from_x509_der(end_entity.as_ref())
            .map_err(|_| TlsError::InvalidCertificate(rustls::CertificateError::BadEncoding))?;

        if let Some(expected) = self.expected_key
            && key != expected
        {
            return Err(TlsError::InvalidCertificate(
                rustls::CertificateError::UnknownIssuer,
            ));
        }

        if let Ok(mut slot) = self.observed_key.lock() {
            *slot = Some(key);
        }

        Ok(ServerCertVerified::assertion())
    }

    fn verify_tls12_signature(
        &self,
        message: &[u8],
        cert: &CertificateDer<'_>,
        dss: &DigitallySignedStruct,
    ) -> std::result::Result<HandshakeSignatureValid, TlsError> {
        rustls::crypto::verify_tls12_signature(
            message,
            cert,
            dss,
            &self.provider.signature_verification_algorithms,
        )
    }

    fn verify_tls13_signature(
        &self,
        message: &[u8],
        cert: &CertificateDer<'_>,
        dss: &DigitallySignedStruct,
    ) -> std::result::Result<HandshakeSignatureValid, TlsError> {
        rustls::crypto::verify_tls13_signature(
            message,
            cert,
            dss,
            &self.provider.signature_verification_algorithms,
        )
    }

    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        self.provider
            .signature_verification_algorithms
            .supported_schemes()
    }
}

pub struct EchoLink {
    pub endpoint: Endpoint,
    pub connection: Connection,
    pub local_key: KeyHash,
    pub peer_key: KeyHash,
    pub control_tx: SendStream,
    pub control_rx: RecvStream,
    pub input_tx: SendStream,
    pub _input_rx: RecvStream,
    pub _video_tx: SendStream,
    pub video_rx: RecvStream,
}

impl EchoLink {
    /// Connects to `host:7678` over QUIC/mTLS and opens Echo's three session lanes (control, input, video).
    pub async fn dial(
        dial_host: &str,
        identity: &Identity,
        expected_key: Option<KeyHash>,
        timeout: Duration,
    ) -> Result<Self> {
        let (endpoint, connection, peer_key) = Self::connect(dial_host, identity, expected_key, timeout).await?;
        let (control_tx, control_rx) = open_lane(&connection, Lane::Control).await?;
        let (input_tx, input_rx) = open_lane(&connection, Lane::Input).await?;
        let (video_tx, video_rx) = open_lane(&connection, Lane::Video).await?;
        Ok(Self {
            endpoint,
            connection,
            local_key: identity.key_hash,
            peer_key,
            control_tx,
            control_rx,
            input_tx,
            _input_rx: input_rx,
            _video_tx: video_tx,
            video_rx,
        })
    }

    /// Connects to `host:7678` over QUIC/mTLS and opens no lane: all a viewer does to see a sharing computer is there.
    pub async fn connect(
        dial_host: &str,
        identity: &Identity,
        expected_key: Option<KeyHash>,
        timeout: Duration,
    ) -> Result<(Endpoint, Connection, KeyHash)> {
        let port = std::env::var("ECHO_DIAL_PORT").ok().and_then(|p| p.parse().ok()).unwrap_or(ECHO_PORT);
        let remote_addr = resolve_sockaddr(dial_host, port)?;

        #[allow(deprecated)]
        let provider = Arc::new(rustls::crypto::ring::default_provider());
        let observed_key = Arc::new(Mutex::new(None));
        let verifier = Arc::new(EchoServerCertVerifier {
            expected_key,
            observed_key: observed_key.clone(),
            provider: provider.clone(),
        });

        let cert_chain = vec![CertificateDer::from(identity.cert_der.clone())];
        let priv_key = PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(identity.key_pkcs8_der.clone()));

        let mut tls = rustls::ClientConfig::builder_with_provider(provider)
            .with_protocol_versions(&[&rustls::version::TLS13])
            .context("configuring TLS 1.3")?
            .dangerous()
            .with_custom_certificate_verifier(verifier)
            .with_client_auth_cert(cert_chain, priv_key)
            .context("configuring client P-256 certificate")?;
        tls.alpn_protocols = vec![ECHO_ALPN.to_vec()];

        let quic_crypto = quinn::crypto::rustls::QuicClientConfig::try_from(tls)
            .context("building QUIC TLS config")?;
        let mut client_cfg = ClientConfig::new(Arc::new(quic_crypto));

        let mut transport = TransportConfig::default();
        transport.max_concurrent_bidi_streams(VarInt::from_u32(16));
        transport.keep_alive_interval(Some(Duration::from_secs(5)));
        transport.max_idle_timeout(Some(Duration::from_secs(30).try_into()?));
        // Keep receive windows generous for high-res 4:4:4 Retina keyframes.
        transport.receive_window(VarInt::from_u32(32 * 1024 * 1024));
        transport.stream_receive_window(VarInt::from_u32(16 * 1024 * 1024));
        client_cfg.transport_config(Arc::new(transport));

        let bind_addr = match remote_addr {
            SocketAddr::V4(_) => SocketAddr::new(IpAddr::V4(Ipv4Addr::UNSPECIFIED), 0),
            SocketAddr::V6(_) => SocketAddr::new(IpAddr::V6(Ipv6Addr::UNSPECIFIED), 0),
        };
        let mut endpoint = Endpoint::client(bind_addr).context("creating QUIC UDP endpoint")?;
        endpoint.set_default_client_config(client_cfg);

        // Server name is ignored by both peers (identity is key hash), use a valid DNS stub.
        let connecting = endpoint
            .connect(remote_addr, "echo.local")
            .with_context(|| format!("starting QUIC connect to {remote_addr}"))?;

        let connection = tokio::time::timeout(timeout, connecting)
            .await
            .with_context(|| format!("{dial_host} didn't answer. Check that Echo is open and sharing there."))?
            .with_context(|| format!("Couldn't connect to {dial_host}."))?;

        let peer_key = observed_key
            .lock()
            .ok()
            .and_then(|g| *g)
            .context("peer did not present a valid P-256 certificate")?;
        Ok((endpoint, connection, peer_key))
    }

    /// Runs Echo's viewer admission + commit-reveal pairing handshake on the control lane.
    /// Returns the shared Mac's display name once admitted.
    pub async fn admit<F, Fut>(
        &mut self,
        viewer_name: &str,
        knows_mac: bool,
        confirm_pairing: F,
    ) -> Result<String>
    where
        F: FnOnce(String, String) -> Fut,
        Fut: std::future::Future<Output = bool>,
    {
        send_control(
            &mut self.control_tx,
            &ControlMessage::Hello {
                name: viewer_name.to_owned(),
                // Scratch switch: say what an iPhone or iPad says, to see how a sharing computer treats one.
                device: match std::env::var("ECHO_VIEWER_KIND").as_deref() {
                    Ok("iphone") => ViewerKind::IPhone,
                    Ok("ipad") => ViewerKind::IPad,
                    _ => ViewerKind::Mac,
                },
            },
        )
        .await?;

        let welcome = tokio::time::timeout(
            Duration::from_secs(10),
            recv_control(&mut self.control_rx, UNPAIRED_MAX_BODY),
        )
        .await
        .context("timed out waiting for Welcome from Mac")??;

        let (mac_name, paired) = match welcome {
            ControlMessage::Welcome { name, paired } => {
                let display = if name.is_empty() {
                    "Mac".to_owned()
                } else {
                    name
                };
                (display, paired)
            }
            other => bail!("expected Welcome, received kind {}", other.kind()),
        };

        if paired {
            if !knows_mac {
                bail!(
                    "{mac_name} thinks we are already paired, but this Linux machine has no saved key for it; forget this device in Echo on {mac_name} and pair again"
                );
            }
            return Ok(mac_name);
        }

        // First-time commit-reveal pairing
        let mut viewer_value = [0u8; 32];
        rand::thread_rng().fill_bytes(&mut viewer_value);
        let commitment = pairing_commitment(&viewer_value);

        send_control(&mut self.control_tx, &ControlMessage::PairCommit { commitment }).await?;

        let host_value = match tokio::time::timeout(
            Duration::from_secs(10),
            recv_control(&mut self.control_rx, UNPAIRED_MAX_BODY),
        )
        .await
        .context("timed out waiting for PairValue from Mac")??
        {
            ControlMessage::PairValue { value } => value,
            ControlMessage::PairResult { allowed: false } => {
                bail!("{mac_name} is busy or declined pairing");
            }
            other => bail!("expected PairValue, received kind {}", other.kind()),
        };

        send_control(
            &mut self.control_tx,
            &ControlMessage::PairReveal {
                value: viewer_value,
            },
        )
        .await?;

        let code = pairing_code(self.peer_key, self.local_key, &host_value, &viewer_value);

        // Wait concurrently for both local confirmation and remote PairResult (up to 65s).
        let remote_fut = async {
            match tokio::time::timeout(
                Duration::from_secs(70),
                recv_control(&mut self.control_rx, UNPAIRED_MAX_BODY),
            )
            .await
            {
                Ok(Ok(ControlMessage::PairResult { allowed })) => Ok(allowed),
                Ok(Ok(other)) => bail!("unexpected message during pairing, kind {}", other.kind()),
                Ok(Err(e)) => Err(e),
                Err(_) => bail!("pairing timed out waiting for approval on {mac_name}"),
            }
        };

        let local_fut = confirm_pairing(mac_name.clone(), code);

        // Both have to say yes, in whichever order; a no from either ends it at once, not when the other has
        // answered too.
        let allowed = {
            tokio::pin!(local_fut, remote_fut);
            let (mut here, mut there) = (false, None);
            loop {
                tokio::select! {
                    matched = &mut local_fut, if !here => {
                        if !matched {
                            break None;
                        }
                        here = true;
                    }
                    allowed = &mut remote_fut, if there.is_none() => there = Some(allowed),
                }
                match &there {
                    Some(Ok(true)) if !here => {}
                    Some(_) => break there,
                    None => {}
                }
            }
        };
        match allowed {
            None => {
                self.connection.close(0u32.into(), b"pairing cancelled");
                bail!("pairing cancelled locally");
            }
            Some(allowed) => {
                if !allowed? {
                    bail!("{mac_name} declined pairing");
                }
            }
        }

        Ok(mac_name)
    }
}

/// A stream for one transfer.
pub async fn open_file_lane(connection: &Connection) -> Result<(SendStream, RecvStream)> {
    tokio::time::timeout(SIDE_LIMIT, open_lane(connection, Lane::File)).await.context("no stream opened in time")?
}

async fn open_lane(conn: &Connection, lane: Lane) -> Result<(SendStream, RecvStream)> {
    let (mut tx, rx) = conn
        .open_bi()
        .await
        .with_context(|| format!("opening QUIC stream for lane {lane:?}"))?;
    tx.write_all(&[lane as u8])
        .await
        .with_context(|| format!("writing lane byte for {lane:?}"))?;
    Ok((tx, rx))
}

fn resolve_sockaddr(host: &str, port: u16) -> Result<SocketAddr> {
    if let Ok(ip) = host.parse::<IpAddr>() {
        return Ok(SocketAddr::new(ip, port));
    }
    let mut addrs: Vec<SocketAddr> = (host, port)
        .to_socket_addrs()
        .with_context(|| format!("resolving {host}:{port}"))?
        .collect();
    // Prefer IPv4 first (Tailscale 100.x.y.z) for lowest-hassle connectivity.
    addrs.sort_by_key(|a| if a.is_ipv4() { 0 } else { 1 });
    addrs
        .into_iter()
        .next()
        .with_context(|| format!("no addresses resolved for {host}:{port}"))
}

pub async fn send_control(tx: &mut SendStream, msg: &ControlMessage) -> Result<()> {
    tx.write_all(&msg.encode()).await.context("sending control message")
}

pub async fn recv_control(rx: &mut RecvStream, max_len: usize) -> Result<ControlMessage> {
    let (kind, body) = read_framed(rx, max_len).await?;
    ControlMessage::decode(kind, &body).context("decoding control message")
}

/// Reads the next known control message, silently skipping unknown future message kinds
/// within the same wire version (matching `ViewerSession+Control.swift`'s `receiveKnown`).
pub async fn recv_control_known(rx: &mut RecvStream, max_len: usize) -> Result<ControlMessage> {
    loop {
        let (kind, body) = read_framed(rx, max_len).await?;
        match ControlMessage::decode(kind, &body) {
            Ok(msg) => return Ok(msg),
            Err(WireError::UnknownKind(k)) => {
                tracing::debug!("Ignoring unknown future control message kind {k}");
                continue;
            }
            Err(e) => return Err(e).context("decoding control message"),
        }
    }
}

pub async fn send_input(tx: &mut SendStream, msg: &InputMessage) -> Result<()> {
    let mut bytes = msg.encode();
    let sent = tx.write_all(&bytes).await.context("sending input message");
    if matches!(msg, InputMessage::Unlock { .. }) {
        crate::wire::wipe_bytes(&mut bytes);
    }
    sent
}

pub async fn recv_video(rx: &mut RecvStream) -> Result<VideoFrame> {
    let (kind, body) = read_framed(rx, Lane::Video.max_body_len()).await?;
    VideoFrame::decode(kind, &body).context("decoding video frame")
}

pub async fn send_file(tx: &mut (impl AsyncWrite + Unpin), msg: &FileMessage) -> Result<()> {
    tx.write_all(&msg.encode()).await.context("sending file message")
}

pub async fn recv_file(rx: &mut RecvStream) -> Result<FileMessage> {
    let (kind, body) = read_framed(rx, Lane::File.max_body_len()).await?;
    FileMessage::decode(kind, &body).context("decoding file message")
}

/// The next message on a file's stream: none once the stream ended or was lost. One that ends in the middle of a
/// message was sent wrong.
pub async fn next_file(rx: &mut (impl AsyncRead + Unpin)) -> Option<Heard> {
    let mut header = [0u8; HEADER_SIZE];
    let begun = rx.read(&mut header).await.ok().filter(|count| *count > 0)?;
    let garbled = |_| io::Error::from(io::ErrorKind::InvalidData);
    let message = async {
        rx.read_exact(&mut header[begun..]).await?;
        let (length, kind) = decode_header(header, Lane::File.max_body_len()).map_err(garbled)?;
        let mut body = vec![0u8; length];
        rx.read_exact(&mut body).await?;
        FileMessage::decode(kind, &body).map_err(garbled)
    };
    match message.await {
        Ok(message) => Some(Heard::Message(message)),
        Err(error) if matches!(error.kind(), io::ErrorKind::InvalidData | io::ErrorKind::UnexpectedEof) => {
            Some(Heard::Garbled)
        }
        Err(_) => None,
    }
}

async fn read_framed(rx: &mut RecvStream, max_len: usize) -> Result<(u8, Vec<u8>)> {
    let mut hdr = [0u8; HEADER_SIZE];
    rx.read_exact(&mut hdr).await.context("reading message header")?;
    let (len, kind) = decode_header(hdr, max_len)?;
    let mut body = vec![0u8; len];
    if len > 0 {
        rx.read_exact(&mut body).await.context("reading message body")?;
    }
    Ok((kind, body))
}

// ============================================================================
// The sharing side: this computer listens, and a viewer opens the lanes.
// ============================================================================

/// How long a connection has to finish its handshake, and then to open its three lanes, as `LinkParameters.laneLimit`
/// gives a Mac.
const LANE_LIMIT: Duration = Duration::from_secs(5);

/// What a viewer not let in yet may make this computer hold: its three lanes, and 64 KiB in all, where a pairing takes
/// a few hundred bytes. Not measured.
const DOOR_STREAMS: u32 = 3;
const DOOR_WINDOW: u32 = 64 * 1024;
/// What one in a session may: a stream for each file it sends beside its lanes, and room for several of the longest
/// messages, a clipboard's 256 KiB, on the way at once. Not measured.
const SESSION_STREAMS: u32 = 16;
const SESSION_WINDOW: u32 = 4 * 1024 * 1024;

/// How much sound waits for a link that has stalled before the oldest goes, in bytes, with those a packet takes beside
/// its own: 120 to 190 ms in stereo. A viewer lets no more than 150 ms wait, so what comes later than that is cut there.
const SOUND_WAITS: usize = 2 * 1024;

/// Takes any viewer's self-signed P-256 certificate and checks its handshake signature. Whether that key may come in
/// is decided after the handshake, on the control lane: a key the person here allowed is welcomed, another pairs.
#[derive(Debug)]
struct AnyViewerCertVerifier {
    provider: Arc<rustls::crypto::CryptoProvider>,
}

impl ClientCertVerifier for AnyViewerCertVerifier {
    fn root_hint_subjects(&self) -> &[DistinguishedName] {
        &[]
    }

    fn verify_client_cert(
        &self,
        end_entity: &CertificateDer<'_>,
        _intermediates: &[CertificateDer<'_>],
        _now: UnixTime,
    ) -> std::result::Result<ClientCertVerified, TlsError> {
        KeyHash::from_x509_der(end_entity.as_ref())
            .map_err(|_| TlsError::InvalidCertificate(rustls::CertificateError::BadEncoding))?;
        Ok(ClientCertVerified::assertion())
    }

    fn verify_tls12_signature(
        &self,
        message: &[u8],
        cert: &CertificateDer<'_>,
        dss: &DigitallySignedStruct,
    ) -> std::result::Result<HandshakeSignatureValid, TlsError> {
        rustls::crypto::verify_tls12_signature(
            message,
            cert,
            dss,
            &self.provider.signature_verification_algorithms,
        )
    }

    fn verify_tls13_signature(
        &self,
        message: &[u8],
        cert: &CertificateDer<'_>,
        dss: &DigitallySignedStruct,
    ) -> std::result::Result<HandshakeSignatureValid, TlsError> {
        rustls::crypto::verify_tls13_signature(
            message,
            cert,
            dss,
            &self.provider.signature_verification_algorithms,
        )
    }

    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        self.provider
            .signature_verification_algorithms
            .supported_schemes()
    }
}

/// One viewer's connection to this computer: who it is, as its handshake proved, and its three lanes.
pub struct ViewerLink {
    pub connection: Connection,
    pub local_key: KeyHash,
    pub peer_key: KeyHash,
    pub control_tx: SendStream,
    pub control_rx: RecvStream,
    pub input_rx: RecvStream,
    pub video_tx: SendStream,
}

impl ViewerLink {
    /// It was let in: from now on it may send as much as a session does.
    pub fn open_wide(&self) {
        self.connection.set_max_concurrent_bi_streams(VarInt::from_u32(SESSION_STREAMS));
        self.connection.set_receive_window(VarInt::from_u32(SESSION_WINDOW));
    }
}

/// Listens on Echo's port, on every interface, with this computer's certificate.
pub fn listen(identity: &Identity, port: u16) -> Result<Endpoint> {
    #[allow(deprecated)]
    let provider = Arc::new(rustls::crypto::ring::default_provider());
    let verifier = Arc::new(AnyViewerCertVerifier {
        provider: provider.clone(),
    });
    let cert_chain = vec![CertificateDer::from(identity.cert_der.clone())];
    let key = PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(identity.key_pkcs8_der.clone()));

    let mut tls = rustls::ServerConfig::builder_with_provider(provider)
        .with_protocol_versions(&[&rustls::version::TLS13])
        .context("configuring TLS 1.3")?
        .with_client_cert_verifier(verifier)
        .with_single_cert(cert_chain, key)
        .context("configuring this computer's P-256 certificate")?;
    tls.alpn_protocols = vec![ECHO_ALPN.to_vec()];

    let crypto = quinn::crypto::rustls::QuicServerConfig::try_from(tls).context("building QUIC TLS config")?;
    let mut config = quinn::ServerConfig::with_crypto(Arc::new(crypto));
    let mut transport = TransportConfig::default();
    transport.max_concurrent_bidi_streams(VarInt::from_u32(DOOR_STREAMS));
    transport.max_concurrent_uni_streams(VarInt::from_u32(0));
    transport.receive_window(VarInt::from_u32(DOOR_WINDOW));
    transport.datagram_send_buffer_size(SOUND_WAITS);
    transport.keep_alive_interval(Some(Duration::from_secs(5)));
    transport.max_idle_timeout(Some(Duration::from_secs(30).try_into()?));
    config.transport_config(Arc::new(transport));

    let address = SocketAddr::new(IpAddr::V6(Ipv6Addr::UNSPECIFIED), port);
    Endpoint::server(config, address).with_context(|| format!("listening on UDP port {port}"))
}

/// Finishes a viewer's handshake and takes its three lanes, each named by its first byte.
pub async fn accept(incoming: quinn::Incoming, local_key: KeyHash) -> Result<ViewerLink> {
    let connection = tokio::time::timeout(LANE_LIMIT, incoming)
        .await
        .context("a viewer didn't finish its handshake")?
        .context("QUIC handshake with a viewer failed")?;
    let peer_key = connection
        .peer_identity()
        .and_then(|identity| identity.downcast::<Vec<CertificateDer<'static>>>().ok())
        .and_then(|chain| chain.first().and_then(|cert| KeyHash::from_x509_der(cert.as_ref()).ok()))
        .context("the viewer presented no P-256 certificate")?;

    let (mut control, mut input, mut video) = (None, None, None);
    let lanes = async {
        while control.is_none() || input.is_none() || video.is_none() {
            let (tx, mut rx) = connection.accept_bi().await.context("the viewer left before opening its lanes")?;
            let mut first = [0u8; 1];
            rx.read_exact(&mut first).await.context("reading a lane's first byte")?;
            match Lane::from_byte(first[0]) {
                Ok(Lane::Control) if control.is_none() => control = Some((tx, rx)),
                Ok(Lane::Input) if input.is_none() => input = Some((tx, rx)),
                Ok(Lane::Video) if video.is_none() => video = Some((tx, rx)),
                _ => bail!("the viewer opened lane {} before its session", first[0]),
            }
        }
        Ok(())
    };
    tokio::time::timeout(LANE_LIMIT, lanes)
        .await
        .context("the viewer connected and opened no lanes")??;

    let (Some((control_tx, control_rx)), Some((_, input_rx)), Some((video_tx, _))) = (control, input, video) else {
        bail!("a lane is missing");
    };
    Ok(ViewerLink {
        connection,
        local_key,
        peer_key,
        control_tx,
        control_rx,
        input_rx,
        video_tx,
    })
}

/// The next input message of a kind this version knows.
pub async fn recv_input_known(rx: &mut RecvStream) -> Result<InputMessage> {
    loop {
        let (kind, mut body) = read_framed(rx, Lane::Input.max_body_len()).await?;
        let message = InputMessage::decode(kind, &body);
        if matches!(message, Ok(InputMessage::Unlock { .. })) {
            crate::wire::wipe_bytes(&mut body);
        }
        match message {
            Err(WireError::UnknownKind(_)) => continue,
            other => return other.context("decoding input message"),
        }
    }
}

pub async fn send_video(tx: &mut SendStream, frame: &VideoFrame) -> Result<()> {
    tx.write_all(&frame.encode()).await.context("sending video frame")
}
