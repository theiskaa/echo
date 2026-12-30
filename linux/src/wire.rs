//! EchoWire v5 binary codec — byte-for-byte compatible with Sources/EchoWire.
#![allow(dead_code)]

use std::fmt;

pub const WIRE_VERSION: u16 = 5;
pub const MAGIC: &[u8; 4] = b"ECHO";
pub const HEADER_SIZE: usize = 5;
pub const CLIPBOARD_MAX_BYTES: usize = 256 * 1024;
pub const TYPED_TEXT_MAX_BYTES: usize = 4096;
/// What a held key's delay and interval may be, in microseconds: both of them, or both zero where keys don't repeat.
pub const KEY_REPEAT_MICROS: std::ops::RangeInclusive<u32> = 1_000..=60_000_000;
pub const VIDEO_MAX_BYTES: usize = 16 * 1024 * 1024;
pub const FILE_DATA_MAX_BYTES: usize = 64 * 1024;
pub const FILE_BLOCK_MAX_UNPACKED: usize = 16 * (HEADER_SIZE + FILE_DATA_MAX_BYTES);
pub const FILE_CREDIT_WINDOW: usize = 256 * 1024;
pub const FILE_OFFER_MAX_ITEMS: u32 = 100_000;
pub const DISPLAYS_MAX: usize = 16;
pub const DRAG_MAX_ITEMS: usize = 64;
pub const ROUTES_MAX: usize = 8;
pub const TAILNET_MACS_MAX: usize = 24;
pub const SOUND_COOKIE_MAX: usize = 256;
/// Samples a second, in every sound profile, and the longest Opus packet one datagram carries.
pub const SOUND_RATE: u32 = 48_000;
pub const SOUND_OPUS_MAX: usize = 979;
pub const WIRE_PATH_MAX: usize = 32;
pub const WIRE_TEXT_MAX: usize = 255;
pub const INVITE_VERSION: u8 = 1;
pub const INVITE_SECRET_SIZE: usize = 16;
// At level Q, a QR code of version 13 in byte mode, 69 modules a side.
pub const INVITE_TEXT_MAX: usize = 213;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
#[repr(u8)]
pub enum Lane {
    Control = 1,
    Input = 2,
    Video = 3,
    File = 5,
}

impl Lane {
    pub fn from_byte(b: u8) -> Result<Self, WireError> {
        match b {
            1 => Ok(Self::Control),
            2 => Ok(Self::Input),
            3 => Ok(Self::Video),
            5 => Ok(Self::File),
            other => Err(WireError::UnknownLane(other)),
        }
    }

    pub fn max_body_len(self) -> usize {
        match self {
            Self::Control | Self::Input => CLIPBOARD_MAX_BYTES + 64,
            Self::Video => VIDEO_MAX_BYTES,
            Self::File => FILE_DATA_MAX_BYTES,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum WireError {
    Truncated,
    Leftover(usize),
    UnknownKind(u8),
    UnknownLane(u8),
    TooLong(usize),
    NotText,
    NotEcho,
    OtherVersion(u16),
    UnknownValue,
}

impl fmt::Display for WireError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Truncated => write!(f, "message truncated"),
            Self::Leftover(n) => write!(f, "message had {n} leftover bytes"),
            Self::UnknownKind(k) => write!(f, "unknown message kind {k}"),
            Self::UnknownLane(l) => write!(f, "unknown lane {l}"),
            Self::TooLong(n) => write!(f, "message too long ({n} bytes)"),
            Self::NotText => write!(f, "invalid UTF-8 or disallowed text characters"),
            Self::NotEcho => write!(f, "peer is not Echo"),
            Self::OtherVersion(v) => {
                write!(f, "incompatible Echo wire version {v} (expected {WIRE_VERSION})")
            }
            Self::UnknownValue => write!(f, "unknown or out-of-range field value"),
        }
    }
}

impl std::error::Error for WireError {}

/// Whether names and other short text may hold a character: no control, format or line-breaking one (Unicode's
/// categories Cc, Cf, Zl and Zp), as `WireText` in `Sources/EchoWire` refuses them.
pub fn is_allowed_text_char(c: char) -> bool {
    !c.is_control()
        && !matches!(
            c,
            '\u{AD}'
                | '\u{600}'..='\u{605}'
                | '\u{61C}'
                | '\u{6DD}'
                | '\u{70F}'
                | '\u{890}'..='\u{891}'
                | '\u{8E2}'
                | '\u{180E}'
                | '\u{200B}'..='\u{200F}'
                | '\u{2028}'..='\u{202E}'
                | '\u{2060}'..='\u{2064}'
                | '\u{2066}'..='\u{206F}'
                | '\u{FEFF}'
                | '\u{FFF9}'..='\u{FFFB}'
                | '\u{110BD}'
                | '\u{110CD}'
                | '\u{13430}'..='\u{1343F}'
                | '\u{1BCA0}'..='\u{1BCA3}'
                | '\u{1D173}'..='\u{1D17A}'
                | '\u{E0001}'
                | '\u{E0020}'..='\u{E007F}'
        )
}

pub fn fit_wire_text(s: &str) -> String {
    let mut out: String = s.chars().filter(|&c| is_allowed_text_char(c)).collect();
    while out.len() > WIRE_TEXT_MAX {
        out.pop();
    }
    out
}

pub fn is_allowed_path_part(part: &str) -> bool {
    !part.is_empty() && part != "." && part != ".." && !part.as_bytes().contains(&b'/')
}

struct Reader<'a> {
    data: &'a [u8],
    offset: usize,
}

impl<'a> Reader<'a> {
    fn new(data: &'a [u8]) -> Self {
        Self { data, offset: 0 }
    }

    fn u8(&mut self) -> Result<u8, WireError> {
        if self.offset >= self.data.len() {
            return Err(WireError::Truncated);
        }
        let b = self.data[self.offset];
        self.offset += 1;
        Ok(b)
    }

    fn u16(&mut self) -> Result<u16, WireError> {
        let b = self.bytes(2)?;
        Ok(u16::from_le_bytes([b[0], b[1]]))
    }

    fn u32(&mut self) -> Result<u32, WireError> {
        let b = self.bytes(4)?;
        Ok(u32::from_le_bytes([b[0], b[1], b[2], b[3]]))
    }

    fn i32(&mut self) -> Result<i32, WireError> {
        Ok(self.u32()? as i32)
    }

    fn u64(&mut self) -> Result<u64, WireError> {
        let b = self.bytes(8)?;
        Ok(u64::from_le_bytes([
            b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7],
        ]))
    }

    fn flag(&mut self) -> Result<bool, WireError> {
        match self.u8()? {
            0 => Ok(false),
            1 => Ok(true),
            _ => Err(WireError::UnknownValue),
        }
    }

    fn bytes(&mut self, n: usize) -> Result<&'a [u8], WireError> {
        if self.data.len() - self.offset < n {
            return Err(WireError::Truncated);
        }
        let slice = &self.data[self.offset..self.offset + n];
        self.offset += n;
        Ok(slice)
    }

    fn bytes32(&mut self) -> Result<[u8; 32], WireError> {
        let mut out = [0u8; 32];
        out.copy_from_slice(self.bytes(32)?);
        Ok(out)
    }

    fn text(&mut self) -> Result<String, WireError> {
        let len = self.u8()? as usize;
        let raw = self.bytes(len)?;
        let s = std::str::from_utf8(raw).map_err(|_| WireError::NotText)?;
        if !s.chars().all(is_allowed_text_char) {
            return Err(WireError::NotText);
        }
        Ok(s.to_owned())
    }

    fn wire_path(&mut self) -> Result<Vec<String>, WireError> {
        let count = self.u8()? as usize;
        if count == 0 || count > WIRE_PATH_MAX {
            return Err(WireError::UnknownValue);
        }
        let mut parts = Vec::with_capacity(count);
        for _ in 0..count {
            let p = self.text()?;
            if !is_allowed_path_part(&p) {
                return Err(WireError::UnknownValue);
            }
            parts.push(p);
        }
        Ok(parts)
    }

    fn region(&mut self) -> Result<Option<Region>, WireError> {
        let x = self.u16()?;
        let y = self.u16()?;
        let width = self.u16()?;
        let height = self.u16()?;
        if x == 0 && y == 0 && width == 0 && height == 0 {
            return Ok(None);
        }
        if width == 0
            || height == 0
            || (x as u32) + (width as u32) > (u16::MAX as u32)
            || (y as u32) + (height as u32) > (u16::MAX as u32)
        {
            return Err(WireError::UnknownValue);
        }
        Ok(Some(Region {
            x,
            y,
            width,
            height,
        }))
    }

    fn tailnet_route(&mut self) -> Result<TailnetRoute, WireError> {
        let kind = match self.u8()? {
            1 => TailnetRouteKind::Name,
            2 => TailnetRouteKind::Ipv4,
            3 => TailnetRouteKind::Ipv6,
            _ => return Err(WireError::UnknownValue),
        };
        let len = match kind {
            TailnetRouteKind::Name => self.u8()? as usize,
            TailnetRouteKind::Ipv4 => 4,
            TailnetRouteKind::Ipv6 => 16,
        };
        let bytes = self.bytes(len)?.to_vec();
        let ok = match kind {
            TailnetRouteKind::Name => {
                !bytes.is_empty()
                    && bytes.len() <= 253
                    && bytes[0] != b'.'
                    && bytes[bytes.len() - 1] != b'.'
                    && bytes
                        .iter()
                        .all(|b| b.is_ascii_alphanumeric() || *b == b'-' || *b == b'.')
            }
            TailnetRouteKind::Ipv4 => bytes.len() == 4 && bytes[0] == 100 && (bytes[1] & 0xC0) == 0x40,
            TailnetRouteKind::Ipv6 => {
                bytes.len() == 16 && bytes.starts_with(&[0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0])
            }
        };
        if !ok {
            return Err(WireError::UnknownValue);
        }
        Ok(TailnetRoute { kind, bytes })
    }

    fn rest(&mut self) -> &'a [u8] {
        let s = &self.data[self.offset..];
        self.offset = self.data.len();
        s
    }

    fn finish(self) -> Result<(), WireError> {
        let rem = self.data.len() - self.offset;
        if rem != 0 {
            Err(WireError::Leftover(rem))
        } else {
            Ok(())
        }
    }
}

struct Writer {
    buf: Vec<u8>,
}

impl Writer {
    fn new(kind: u8, cap: usize) -> Self {
        let mut buf = Vec::with_capacity(HEADER_SIZE + cap);
        buf.extend_from_slice(&0u32.to_le_bytes());
        buf.push(kind);
        Self { buf }
    }

    fn u8(&mut self, v: u8) {
        self.buf.push(v);
    }

    fn u16(&mut self, v: u16) {
        self.buf.extend_from_slice(&v.to_le_bytes());
    }

    fn u32(&mut self, v: u32) {
        self.buf.extend_from_slice(&v.to_le_bytes());
    }

    fn i32(&mut self, v: i32) {
        self.buf.extend_from_slice(&v.to_le_bytes());
    }

    fn u64(&mut self, v: u64) {
        self.buf.extend_from_slice(&v.to_le_bytes());
    }

    fn flag(&mut self, v: bool) {
        self.buf.push(u8::from(v));
    }

    fn bytes(&mut self, b: &[u8]) {
        self.buf.extend_from_slice(b);
    }

    fn text(&mut self, s: &str) {
        let fitted = fit_wire_text(s);
        self.u8(fitted.len() as u8);
        self.bytes(fitted.as_bytes());
    }

    fn wire_path(&mut self, parts: &[String]) {
        self.u8(parts.len() as u8);
        for p in parts {
            self.text(p);
        }
    }

    fn region(&mut self, r: Option<Region>) {
        match r {
            Some(r) => {
                self.u16(r.x);
                self.u16(r.y);
                self.u16(r.width);
                self.u16(r.height);
            }
            None => {
                self.u16(0);
                self.u16(0);
                self.u16(0);
                self.u16(0);
            }
        }
    }

    fn tailnet_route(&mut self, route: &TailnetRoute) {
        self.u8(route.kind as u8);
        if route.kind == TailnetRouteKind::Name {
            self.u8(route.bytes.len() as u8);
        }
        self.bytes(&route.bytes);
    }

    fn finish(mut self) -> Vec<u8> {
        let body_len = (self.buf.len() - HEADER_SIZE) as u32;
        self.buf[0..4].copy_from_slice(&body_len.to_le_bytes());
        self.buf
    }
}

pub fn decode_header(header: [u8; HEADER_SIZE], max_len: usize) -> Result<(usize, u8), WireError> {
    let len = u32::from_le_bytes([header[0], header[1], header[2], header[3]]) as usize;
    let kind = header[4];
    if len > max_len {
        return Err(WireError::TooLong(len));
    }
    Ok((len, kind))
}

/// What goes before a file's bytes when they leave as they were read, as `FileMessage::Data` has it.
pub fn data_header(length: usize) -> [u8; HEADER_SIZE] {
    let [a, b, c, d] = (length as u32).to_le_bytes();
    [a, b, c, d, 5]
}

fn check_version(r: &mut Reader<'_>) -> Result<(), WireError> {
    let m = r.bytes(4)?;
    if m != MAGIC {
        return Err(WireError::NotEcho);
    }
    let v = r.u16()?;
    if v != WIRE_VERSION {
        return Err(WireError::OtherVersion(v));
    }
    Ok(())
}

fn write_version(w: &mut Writer) {
    w.bytes(MAGIC);
    w.u16(WIRE_VERSION);
}

// ============================================================================
// Control Lane (Lane 1)
// ============================================================================

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum ViewerKind {
    Mac = 1,
    IPhone = 2,
    IPad = 3,
}

impl ViewerKind {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::Mac),
            2 => Ok(Self::IPhone),
            3 => Ok(Self::IPad),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct Region {
    pub x: u16,
    pub y: u16,
    pub width: u16,
    pub height: u16,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DisplayInfo {
    pub id: u32,
    pub name: String,
    pub pixel_width: u32,
    pub pixel_height: u32,
    pub point_width: u32,
    pub point_height: u32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum Notice {
    Locked = 1,
    Unlocked = 2,
    ScreenRecordingOff = 3,
    AccessibilityOff = 4,
    Ended = 5,
    PictureFailed = 6,
    WatchOnly = 7,
    ControlBack = 8,
    ClipboardNotAllowed = 9,
    FilesUnreadable = 10,
}

impl Notice {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::Locked),
            2 => Ok(Self::Unlocked),
            3 => Ok(Self::ScreenRecordingOff),
            4 => Ok(Self::AccessibilityOff),
            5 => Ok(Self::Ended),
            6 => Ok(Self::PictureFailed),
            7 => Ok(Self::WatchOnly),
            8 => Ok(Self::ControlBack),
            9 => Ok(Self::ClipboardNotAllowed),
            10 => Ok(Self::FilesUnreadable),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum PointerShape {
    Arrow = 1,
    IBeam = 2,
    PointingHand = 3,
    OpenHand = 4,
    ClosedHand = 5,
    Crosshair = 6,
    NotAllowed = 7,
    ResizeLeftRight = 8,
    ResizeUpDown = 9,
    ResizeTopLeftBottomRight = 10,
    ResizeTopRightBottomLeft = 11,
    ZoomIn = 12,
    ZoomOut = 13,
    Copy = 14,
    Link = 15,
    ContextualMenu = 16,
}

impl PointerShape {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::Arrow),
            2 => Ok(Self::IBeam),
            3 => Ok(Self::PointingHand),
            4 => Ok(Self::OpenHand),
            5 => Ok(Self::ClosedHand),
            6 => Ok(Self::Crosshair),
            7 => Ok(Self::NotAllowed),
            8 => Ok(Self::ResizeLeftRight),
            9 => Ok(Self::ResizeUpDown),
            10 => Ok(Self::ResizeTopLeftBottomRight),
            11 => Ok(Self::ResizeTopRightBottomLeft),
            12 => Ok(Self::ZoomIn),
            13 => Ok(Self::ZoomOut),
            14 => Ok(Self::Copy),
            15 => Ok(Self::Link),
            16 => Ok(Self::ContextualMenu),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum SystemAction {
    MissionControl = 1,
    AppWindows = 2,
    DesktopRight = 3,
    DesktopLeft = 4,
    ShowDesktop = 5,
    Apps = 6,
    NotificationCenter = 7,
    LookUp = 8,
}

impl SystemAction {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::MissionControl),
            2 => Ok(Self::AppWindows),
            3 => Ok(Self::DesktopRight),
            4 => Ok(Self::DesktopLeft),
            5 => Ok(Self::ShowDesktop),
            6 => Ok(Self::Apps),
            7 => Ok(Self::NotificationCenter),
            8 => Ok(Self::LookUp),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FocusField {
    Unknown = 0,
    NotText = 1,
    Text = 2,
    Secret = 3,
}

impl FocusField {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            0 => Ok(Self::Unknown),
            1 => Ok(Self::NotText),
            2 => Ok(Self::Text),
            3 => Ok(Self::Secret),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum InviteSpent {
    Used = 1,
    RanOut = 2,
}

impl InviteSpent {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::Used),
            2 => Ok(Self::RanOut),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum TailnetRouteKind {
    Name = 1,
    Ipv4 = 2,
    Ipv6 = 3,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TailnetRoute {
    pub kind: TailnetRouteKind,
    pub bytes: Vec<u8>,
}

/// What the code a sharing computer shows carries, for a viewer that reads it with its camera: the computer's key
/// hash, a secret good once for a minute, its name, and where to dial it. Drawn and read, never sent on a lane.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Invite {
    pub key: [u8; 32],
    pub secret: [u8; INVITE_SECRET_SIZE],
    pub name: String,
    pub host: Option<String>,
    pub route: Option<TailnetRoute>,
}

impl Invite {
    const PREFIX: &'static str = "ECHO ";
    // What the line leaves for the invite: base64url writes three bytes as four characters.
    const LONGEST: usize = (INVITE_TEXT_MAX - Self::PREFIX.len()) / 4 * 3;
    // The version, the key, the secret, and the bytes that count the name, the host and the routes.
    const FIXED: usize = 1 + 32 + INVITE_SECRET_SIZE + 3;

    /// None for a host that isn't one label and `.local`, or a route that is a name. The name is cut at a
    /// character boundary so the code's line fits; nothing else is.
    pub fn new(
        key: [u8; 32],
        secret: [u8; INVITE_SECRET_SIZE],
        name: &str,
        host: Option<&str>,
        route: Option<TailnetRoute>,
    ) -> Option<Self> {
        if !host.is_none_or(Self::is_local)
            || route.as_ref().is_some_and(|route| route.kind == TailnetRouteKind::Name)
        {
            return None;
        }
        let room = Self::LONGEST
            - Self::FIXED
            - host.map_or(0, str::len)
            - route.as_ref().map_or(0, |route| 1 + route.bytes.len());
        let mut fitted = fit_wire_text(name);
        while fitted.len() > room {
            fitted.pop();
        }
        Some(Self {
            key,
            secret,
            name: fitted,
            host: host.map(str::to_owned),
            route,
        })
    }

    // One DNS label, then `.local`: a name only this network answers, so a code can't send a viewer anywhere else.
    fn is_local(host: &str) -> bool {
        let Some(label) = host.as_bytes().strip_suffix(b".local") else {
            return false;
        };
        (1..=63).contains(&label.len())
            && label[0] != b'-'
            && label[label.len() - 1] != b'-'
            && label.iter().all(|b| b.is_ascii_alphanumeric() || *b == b'-')
    }

    /// Where a viewer dials: the `.local` host, or the address in the tailnet.
    pub fn address(&self) -> Option<String> {
        self.host.clone().or_else(|| match self.route.as_ref()?.bytes.as_slice() {
            [a, b, c, d] => Some(std::net::Ipv4Addr::new(*a, *b, *c, *d).to_string()),
            bytes => Some(std::net::Ipv6Addr::from(<[u8; 16]>::try_from(bytes).ok()?).to_string()),
        })
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut w = Writer::new(0, Self::LONGEST);
        w.u8(INVITE_VERSION);
        w.bytes(&self.key);
        w.bytes(&self.secret);
        w.text(&self.name);
        w.text(self.host.as_deref().unwrap_or(""));
        w.flag(self.route.is_some());
        if let Some(route) = &self.route {
            w.tailnet_route(route);
        }
        w.finish().split_off(HEADER_SIZE)
    }

    pub fn decode(bytes: &[u8]) -> Result<Self, WireError> {
        let mut r = Reader::new(bytes);
        let version = r.u8()?;
        if version != INVITE_VERSION {
            return Err(WireError::OtherVersion(version as u16));
        }
        let key = r.bytes32()?;
        let mut secret = [0u8; INVITE_SECRET_SIZE];
        secret.copy_from_slice(r.bytes(INVITE_SECRET_SIZE)?);
        let name = r.text()?;
        let host = r.text()?;
        let route = match r.u8()? {
            0 => None,
            1 => Some(r.tailnet_route()?),
            _ => return Err(WireError::UnknownValue),
        };
        r.finish()?;
        let host = (!host.is_empty()).then_some(host.as_str());
        Self::new(key, secret, &name, host, route).ok_or(WireError::UnknownValue)
    }

    /// The one line the code holds: `ECHO`, a space, and the invite in base64url with no padding.
    pub fn text(&self) -> String {
        use base64::Engine;
        let base64 = base64::engine::general_purpose::URL_SAFE_NO_PAD.encode(self.encode());
        format!("{}{base64}", Self::PREFIX)
    }

    /// Reads the line a code holds.
    pub fn from_text(text: &str) -> Result<Self, WireError> {
        use base64::Engine;
        let base64 = match text.strip_prefix(Self::PREFIX) {
            Some(base64) if text.len() <= INVITE_TEXT_MAX => base64,
            _ => return Err(WireError::NotEcho),
        };
        let bytes = base64::engine::general_purpose::URL_SAFE_NO_PAD
            .decode(base64)
            .map_err(|_| WireError::NotEcho)?;
        Self::decode(&bytes)
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TailnetMac {
    pub name: String,
    pub route: TailnetRoute,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum SoundProfile {
    Local = 1,
    Tailnet = 2,
    PoorPath = 3,
    Cellular = 4,
    LowData = 5,
}

impl SoundProfile {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::Local),
            2 => Ok(Self::Tailnet),
            3 => Ok(Self::PoorPath),
            4 => Ok(Self::Cellular),
            5 => Ok(Self::LowData),
            _ => Err(WireError::UnknownValue),
        }
    }

    /// The encoder's target, in bits a second for all channels together.
    pub fn bit_rate(self) -> u32 {
        match self {
            Self::Local => 96_000,
            Self::Tailnet => 80_000,
            Self::PoorPath => 64_000,
            Self::Cellular => 48_000,
            Self::LowData => 32_000,
        }
    }

    pub fn channels(self) -> usize {
        if matches!(self, Self::Cellular | Self::LowData) { 1 } else { 2 }
    }

    /// Samples of each channel in one packet: 480 is 10 ms, 960 is 20 ms.
    pub fn frames(self) -> usize {
        if self == Self::Local { 480 } else { 960 }
    }

    /// Whether it costs no more than another in bits and packets a second, as the sharing computer's choice may.
    pub fn costs_no_more_than(self, other: Self) -> bool {
        self.bit_rate() <= other.bit_rate() && self.frames() >= other.frames()
    }
}

/// One datagram of sound: an Opus packet of a setup's profile or, with none, the mark that a run of sound ended in
/// silence. It is its kind, then its body to the end, with no length before it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SoundPacket {
    /// The setup it belongs to.
    pub epoch: u32,
    /// The run of sound between two silences it belongs to, 1 or more, and its place in it, from 0.
    pub run: u32,
    pub sequence: u32,
    /// When its first sample was played, in nanoseconds of the sharing computer's own clock.
    pub first_sample: u64,
    pub opus: Vec<u8>,
}

impl SoundPacket {
    const HEADER: usize = 21;

    pub fn is_quiet(&self) -> bool {
        self.opus.is_empty()
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut bytes = Vec::with_capacity(Self::HEADER + self.opus.len());
        bytes.push(if self.is_quiet() { 2 } else { 1 });
        for number in [self.epoch, self.run, self.sequence] {
            bytes.extend_from_slice(&number.to_le_bytes());
        }
        bytes.extend_from_slice(&self.first_sample.to_le_bytes());
        bytes.extend_from_slice(&self.opus);
        bytes
    }

    pub fn decode(datagram: &[u8]) -> Result<Self, WireError> {
        if datagram.len() > Self::HEADER + SOUND_OPUS_MAX {
            return Err(WireError::TooLong(datagram.len()));
        }
        let mut r = Reader::new(datagram);
        let kind = r.u8()?;
        if !matches!(kind, 1 | 2) {
            return Err(WireError::UnknownKind(kind));
        }
        let (epoch, run, sequence, first_sample) = (r.u32()?, r.u32()?, r.u32()?, r.u64()?);
        let opus = r.rest().to_vec();
        if (kind == 2) != opus.is_empty() || epoch == 0 || run == 0 {
            return Err(WireError::UnknownValue);
        }
        Ok(Self { epoch, run, sequence, first_sample, opus })
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SoundSetup {
    pub epoch: u32,
    pub profile: SoundProfile,
    pub cookie: Vec<u8>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum SoundAnswer {
    Off,
    Denied,
    Unavailable,
    Configured(SoundSetup),
    Listening,
    Stopped,
    Asking,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FilePurpose {
    Dropped = 1,
    PastedFiles = 2,
    PastedPicture = 3,
    Dragged = 4,
    Kept = 5,
}

impl FilePurpose {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::Dropped),
            2 => Ok(Self::PastedFiles),
            3 => Ok(Self::PastedPicture),
            4 => Ok(Self::Dragged),
            5 => Ok(Self::Kept),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum DragItemKind {
    File = 1,
    Folder = 2,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DragItem {
    pub kind: DragItemKind,
    pub name: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ControlMessage {
    Hello {
        name: String,
        device: ViewerKind,
    },
    Welcome {
        name: String,
        paired: bool,
    },
    PairCommit {
        commitment: [u8; 32],
    },
    PairValue {
        value: [u8; 32],
    },
    PairReveal {
        value: [u8; 32],
    },
    PairResult {
        allowed: bool,
    },
    Displays(Vec<DisplayInfo>),
    Viewport {
        display: u32,
        width: u32,
        height: u32,
        region: Option<Region>,
        ask: u32,
    },
    StreamStarted {
        generation: u32,
        display: u32,
        width: u32,
        height: u32,
        region: Option<Region>,
        answers: u32,
        place: u32,
    },
    KeyFrameRequest {
        generation: u32,
    },
    Notice(Notice),
    ClockProbe {
        id: u32,
        sent: u64,
    },
    ClockReply {
        id: u32,
        sent: u64,
        received: u64,
        replied: u64,
    },
    Beat {
        every: u16,
    },
    PointerShape(PointerShape),
    Clipboard(String),
    FilesOffered {
        id: u32,
        purpose: FilePurpose,
        items: u32,
        bytes: u64,
        name: String,
    },
    DragOffered {
        id: u32,
        items: Vec<DragItem>,
    },
    Routes(Vec<TailnetRoute>),
    FrameCap(u8),
    Focus {
        window: Option<Region>,
        caret: Option<Region>,
        field: FocusField,
        turn: u8,
    },
    ActionOff(SystemAction),
    FocusWanted(bool),
    PairInvite {
        proof: [u8; 32],
    },
    InviteSpent(InviteSpent),
    TailnetWanted,
    TailnetMacs(Vec<TailnetMac>),
    KeyRepeatPace {
        delay_us: u32,
        interval_us: u32,
    },
    KeyRepeatWanted,
    SoundWanted {
        request: u32,
        profile: Option<SoundProfile>,
    },
    SoundState {
        request: u32,
        answer: SoundAnswer,
    },
    SoundReady {
        request: u32,
        epoch: u32,
    },
    KeepsSentFiles,
    KeepsSentFilesWanted,
    NothingCopied {
        heard: u32,
    },
    MayUnlock(bool),
    Lid(bool),
    TypesLate,
    OtherAccount,
}

impl ControlMessage {
    /// Its number on the wire: what the log says of a message, which may hold a file's name or copied text.
    pub fn kind(&self) -> u8 {
        self.encode()[HEADER_SIZE - 1]
    }

    pub fn encode(&self) -> Vec<u8> {
        match self {
            Self::Hello { name, device } => {
                let mut w = Writer::new(1, 6 + 1 + name.len() + 1);
                write_version(&mut w);
                w.text(name);
                w.u8(*device as u8);
                w.finish()
            }
            Self::Welcome { name, paired } => {
                let mut w = Writer::new(2, 6 + 1 + name.len() + 1);
                write_version(&mut w);
                w.text(name);
                w.flag(*paired);
                w.finish()
            }
            Self::PairCommit { commitment } => {
                let mut w = Writer::new(3, 32);
                w.bytes(commitment);
                w.finish()
            }
            Self::PairValue { value } => {
                let mut w = Writer::new(4, 32);
                w.bytes(value);
                w.finish()
            }
            Self::PairReveal { value } => {
                let mut w = Writer::new(5, 32);
                w.bytes(value);
                w.finish()
            }
            Self::PairResult { allowed } => {
                let mut w = Writer::new(6, 1);
                w.flag(*allowed);
                w.finish()
            }
            Self::Displays(list) => {
                let mut w = Writer::new(7, 1 + list.len() * 32);
                w.u8(list.len().min(DISPLAYS_MAX) as u8);
                for d in list.iter().take(DISPLAYS_MAX) {
                    w.u32(d.id);
                    w.text(&d.name);
                    w.u32(d.pixel_width);
                    w.u32(d.pixel_height);
                    w.u32(d.point_width);
                    w.u32(d.point_height);
                }
                w.finish()
            }
            Self::Viewport {
                display,
                width,
                height,
                region,
                ask,
            } => {
                let mut w = Writer::new(8, 24);
                w.u32(*display);
                w.u32(*width);
                w.u32(*height);
                w.region(*region);
                w.u32(*ask);
                w.finish()
            }
            Self::StreamStarted {
                generation,
                display,
                width,
                height,
                region,
                answers,
                place,
            } => {
                let mut w = Writer::new(9, 32);
                w.u32(*generation);
                w.u32(*display);
                w.u32(*width);
                w.u32(*height);
                w.region(*region);
                w.u32(*answers);
                w.u32(*place);
                w.finish()
            }
            Self::KeyFrameRequest { generation } => {
                let mut w = Writer::new(10, 4);
                w.u32(*generation);
                w.finish()
            }
            Self::Notice(n) => {
                let mut w = Writer::new(11, 1);
                w.u8(*n as u8);
                w.finish()
            }
            Self::ClockProbe { id, sent } => {
                let mut w = Writer::new(12, 12);
                w.u32(*id);
                w.u64(*sent);
                w.finish()
            }
            Self::ClockReply {
                id,
                sent,
                received,
                replied,
            } => {
                let mut w = Writer::new(13, 28);
                w.u32(*id);
                w.u64(*sent);
                w.u64(*received);
                w.u64(*replied);
                w.finish()
            }
            Self::Beat { every } => {
                let mut w = Writer::new(14, 2);
                w.u16(*every);
                w.finish()
            }
            Self::PointerShape(shape) => {
                let mut w = Writer::new(15, 1);
                w.u8(*shape as u8);
                w.finish()
            }
            Self::Clipboard(text) => encode_clipboard(text),
            Self::FilesOffered {
                id,
                purpose,
                items,
                bytes,
                name,
            } => {
                let mut w = Writer::new(18, 18 + name.len());
                w.u32(*id);
                w.u8(*purpose as u8);
                w.u32(*items);
                w.u64(*bytes);
                w.text(name);
                w.finish()
            }
            Self::DragOffered { id, items } => {
                let mut w = Writer::new(19, 5 + items.len() * 16);
                w.u32(*id);
                w.u8(items.len() as u8);
                for item in items {
                    w.u8(item.kind as u8);
                    w.text(&item.name);
                }
                w.finish()
            }
            Self::Routes(list) => {
                let mut w = Writer::new(20, 1 + list.len() * 20);
                w.u8(list.len().min(ROUTES_MAX) as u8);
                for r in list.iter().take(ROUTES_MAX) {
                    w.tailnet_route(r);
                }
                w.finish()
            }
            Self::FrameCap(cap) => {
                let mut w = Writer::new(21, 1);
                w.u8(*cap);
                w.finish()
            }
            Self::Focus {
                window,
                caret,
                field,
                turn,
            } => {
                let mut w = Writer::new(22, 18);
                w.region(*window);
                w.region(*caret);
                w.u8(*field as u8);
                w.u8(*turn);
                w.finish()
            }
            Self::ActionOff(action) => {
                let mut w = Writer::new(23, 1);
                w.u8(*action as u8);
                w.finish()
            }
            Self::FocusWanted(wanted) => {
                let mut w = Writer::new(24, 1);
                w.flag(*wanted);
                w.finish()
            }
            Self::PairInvite { proof } => {
                let mut w = Writer::new(25, 32);
                w.bytes(proof);
                w.finish()
            }
            Self::InviteSpent(spent) => {
                let mut w = Writer::new(26, 1);
                w.u8(*spent as u8);
                w.finish()
            }
            Self::TailnetWanted => Writer::new(27, 0).finish(),
            Self::TailnetMacs(list) => {
                let mut w = Writer::new(28, 1 + list.len() * 24);
                w.u8(list.len().min(TAILNET_MACS_MAX) as u8);
                for mac in list.iter().take(TAILNET_MACS_MAX) {
                    w.text(&mac.name);
                    w.tailnet_route(&mac.route);
                }
                w.finish()
            }
            Self::KeyRepeatPace {
                delay_us,
                interval_us,
            } => {
                let mut w = Writer::new(29, 8);
                w.u32(*delay_us);
                w.u32(*interval_us);
                w.finish()
            }
            Self::KeyRepeatWanted => Writer::new(30, 0).finish(),
            Self::SoundWanted { request, profile } => {
                let mut w = Writer::new(31, 5);
                w.u32(*request);
                w.u8(profile.map(|p| p as u8).unwrap_or(0));
                w.finish()
            }
            Self::SoundState { request, answer } => {
                let mut w = Writer::new(33, 40);
                w.u32(*request);
                match answer {
                    SoundAnswer::Off => w.u8(0),
                    SoundAnswer::Denied => w.u8(1),
                    SoundAnswer::Unavailable => w.u8(2),
                    SoundAnswer::Configured(setup) => {
                        w.u8(3);
                        w.u32(setup.epoch);
                        w.u8(setup.profile as u8);
                        w.u16(setup.cookie.len() as u16);
                        w.bytes(&setup.cookie);
                    }
                    SoundAnswer::Listening => w.u8(4),
                    SoundAnswer::Stopped => w.u8(5),
                    SoundAnswer::Asking => w.u8(6),
                }
                w.finish()
            }
            Self::SoundReady { request, epoch } => {
                let mut w = Writer::new(34, 8);
                w.u32(*request);
                w.u32(*epoch);
                w.finish()
            }
            Self::KeepsSentFiles => Writer::new(35, 0).finish(),
            Self::KeepsSentFilesWanted => Writer::new(36, 0).finish(),
            Self::NothingCopied { heard } => {
                let mut w = Writer::new(37, 4);
                w.u32(*heard);
                w.finish()
            }
            Self::MayUnlock(allowed) => {
                let mut w = Writer::new(38, 1);
                w.flag(*allowed);
                w.finish()
            }
            Self::Lid(closed) => {
                let mut w = Writer::new(39, 1);
                w.flag(*closed);
                w.finish()
            }
            Self::TypesLate => Writer::new(40, 0).finish(),
            Self::OtherAccount => Writer::new(41, 0).finish(),
        }
    }

    pub fn decode(kind: u8, body: &[u8]) -> Result<Self, WireError> {
        let mut r = Reader::new(body);
        let msg = match kind {
            1 => {
                check_version(&mut r)?;
                let name = r.text()?;
                let device = ViewerKind::from_u8(r.u8()?)?;
                Self::Hello { name, device }
            }
            2 => {
                check_version(&mut r)?;
                let name = r.text()?;
                let paired = r.flag()?;
                Self::Welcome { name, paired }
            }
            3 => Self::PairCommit {
                commitment: r.bytes32()?,
            },
            4 => Self::PairValue { value: r.bytes32()? },
            5 => Self::PairReveal { value: r.bytes32()? },
            6 => Self::PairResult { allowed: r.flag()? },
            7 => {
                let count = r.u8()? as usize;
                if count > DISPLAYS_MAX {
                    return Err(WireError::UnknownValue);
                }
                let mut list = Vec::with_capacity(count);
                for _ in 0..count {
                    list.push(DisplayInfo {
                        id: r.u32()?,
                        name: r.text()?,
                        pixel_width: r.u32()?,
                        pixel_height: r.u32()?,
                        point_width: r.u32()?,
                        point_height: r.u32()?,
                    });
                }
                Self::Displays(list)
            }
            8 => Self::Viewport {
                display: r.u32()?,
                width: r.u32()?,
                height: r.u32()?,
                region: r.region()?,
                ask: r.u32()?,
            },
            9 => Self::StreamStarted {
                generation: r.u32()?,
                display: r.u32()?,
                width: r.u32()?,
                height: r.u32()?,
                region: r.region()?,
                answers: r.u32()?,
                place: r.u32()?,
            },
            10 => Self::KeyFrameRequest {
                generation: r.u32()?,
            },
            11 => Self::Notice(Notice::from_u8(r.u8()?)?),
            12 => Self::ClockProbe {
                id: r.u32()?,
                sent: r.u64()?,
            },
            13 => Self::ClockReply {
                id: r.u32()?,
                sent: r.u64()?,
                received: r.u64()?,
                replied: r.u64()?,
            },
            14 => {
                let every = r.u16()?;
                if !(50..=60_000).contains(&every) {
                    return Err(WireError::UnknownValue);
                }
                Self::Beat { every }
            }
            15 => Self::PointerShape(PointerShape::from_u8(r.u8()?)?),
            18 => {
                let id = r.u32()?;
                let purpose = FilePurpose::from_u8(r.u8()?)?;
                let items = r.u32()?;
                let bytes = r.u64()?;
                let name = r.text()?;
                let ok = match purpose {
                    FilePurpose::PastedFiles => id > 0 && items > 0 && items <= FILE_OFFER_MAX_ITEMS,
                    FilePurpose::PastedPicture => id > 0 && items == 1,
                    FilePurpose::Dropped | FilePurpose::Dragged | FilePurpose::Kept => false,
                };
                if !ok {
                    return Err(WireError::UnknownValue);
                }
                Self::FilesOffered {
                    id,
                    purpose,
                    items,
                    bytes,
                    name,
                }
            }
            19 => {
                let id = r.u32()?;
                let count = r.u8()? as usize;
                if id == 0 || count == 0 || count > DRAG_MAX_ITEMS {
                    return Err(WireError::UnknownValue);
                }
                let mut items = Vec::with_capacity(count);
                for _ in 0..count {
                    let kind = match r.u8()? {
                        1 => DragItemKind::File,
                        2 => DragItemKind::Folder,
                        _ => return Err(WireError::UnknownValue),
                    };
                    let name = r.text()?;
                    if !is_allowed_path_part(&name) {
                        return Err(WireError::UnknownValue);
                    }
                    items.push(DragItem { kind, name });
                }
                Self::DragOffered { id, items }
            }
            20 => {
                let count = r.u8()? as usize;
                if count > ROUTES_MAX {
                    return Err(WireError::UnknownValue);
                }
                let mut list = Vec::with_capacity(count);
                for _ in 0..count {
                    list.push(r.tailnet_route()?);
                }
                Self::Routes(list)
            }
            21 => {
                let cap = r.u8()?;
                if !matches!(cap, 15 | 30 | 60) {
                    return Err(WireError::UnknownValue);
                }
                Self::FrameCap(cap)
            }
            22 => Self::Focus {
                window: r.region()?,
                caret: r.region()?,
                field: FocusField::from_u8(r.u8()?)?,
                turn: r.u8()?,
            },
            23 => Self::ActionOff(SystemAction::from_u8(r.u8()?)?),
            24 => Self::FocusWanted(r.flag()?),
            25 => Self::PairInvite {
                proof: r.bytes32()?,
            },
            26 => Self::InviteSpent(InviteSpent::from_u8(r.u8()?)?),
            27 => Self::TailnetWanted,
            28 => {
                let count = r.u8()? as usize;
                if count > TAILNET_MACS_MAX {
                    return Err(WireError::UnknownValue);
                }
                let mut list = Vec::with_capacity(count);
                for _ in 0..count {
                    let name = r.text()?;
                    let route = r.tailnet_route()?;
                    if name.is_empty()
                        || name.len() > 63
                        || !name
                            .bytes()
                            .all(|b| b.is_ascii_alphanumeric() || b == b'-')
                        || route.kind == TailnetRouteKind::Name
                    {
                        return Err(WireError::UnknownValue);
                    }
                    list.push(TailnetMac { name, route });
                }
                Self::TailnetMacs(list)
            }
            29 => {
                let delay_us = r.u32()?;
                let interval_us = r.u32()?;
                let ok = (delay_us == 0 && interval_us == 0)
                    || (KEY_REPEAT_MICROS.contains(&delay_us) && KEY_REPEAT_MICROS.contains(&interval_us));
                if !ok {
                    return Err(WireError::UnknownValue);
                }
                Self::KeyRepeatPace {
                    delay_us,
                    interval_us,
                }
            }
            30 => Self::KeyRepeatWanted,
            31 => {
                let request = r.u32()?;
                let byte = r.u8()?;
                if request == 0 {
                    return Err(WireError::UnknownValue);
                }
                let profile = if byte == 0 {
                    None
                } else {
                    Some(SoundProfile::from_u8(byte)?)
                };
                Self::SoundWanted { request, profile }
            }
            32 => Self::Clipboard(decode_clipboard(&mut r)?),
            33 => {
                let request = r.u32()?;
                if request == 0 {
                    return Err(WireError::UnknownValue);
                }
                let answer = match r.u8()? {
                    0 => SoundAnswer::Off,
                    1 => SoundAnswer::Denied,
                    2 => SoundAnswer::Unavailable,
                    3 => {
                        let epoch = r.u32()?;
                        let profile = SoundProfile::from_u8(r.u8()?)?;
                        let len = r.u16()? as usize;
                        if epoch == 0 || len == 0 || len > SOUND_COOKIE_MAX {
                            return Err(WireError::UnknownValue);
                        }
                        let cookie = r.bytes(len)?.to_vec();
                        SoundAnswer::Configured(SoundSetup {
                            epoch,
                            profile,
                            cookie,
                        })
                    }
                    4 => SoundAnswer::Listening,
                    5 => SoundAnswer::Stopped,
                    6 => SoundAnswer::Asking,
                    _ => return Err(WireError::UnknownValue),
                };
                Self::SoundState { request, answer }
            }
            34 => {
                let request = r.u32()?;
                let epoch = r.u32()?;
                if request == 0 || epoch == 0 {
                    return Err(WireError::UnknownValue);
                }
                Self::SoundReady { request, epoch }
            }
            35 => Self::KeepsSentFiles,
            36 => Self::KeepsSentFilesWanted,
            37 => Self::NothingCopied { heard: r.u32()? },
            38 => Self::MayUnlock(r.flag()?),
            39 => Self::Lid(r.flag()?),
            40 => Self::TypesLate,
            41 => Self::OtherAccount,
            other => return Err(WireError::UnknownKind(other)),
        };
        r.finish()?;
        Ok(msg)
    }
}

fn encode_clipboard(text: &str) -> Vec<u8> {
    let mut w = Writer::new(32, 4 + text.len());
    w.u32(text.len() as u32);
    w.bytes(text.as_bytes());
    w.finish()
}

fn decode_clipboard(r: &mut Reader<'_>) -> Result<String, WireError> {
    let len = r.u32()? as usize;
    if len > CLIPBOARD_MAX_BYTES {
        return Err(WireError::TooLong(len));
    }
    let raw = r.bytes(len)?;
    std::str::from_utf8(raw)
        .map(ToOwned::to_owned)
        .map_err(|_| WireError::NotText)
}

// ============================================================================
// Input Lane (Lane 2)
// ============================================================================

pub mod modifiers {
    pub const SHIFT: u8 = 1;
    pub const CONTROL: u8 = 2;
    pub const OPTION: u8 = 4;
    pub const COMMAND: u8 = 8;
    pub const CAPS_LOCK: u8 = 16;
    pub const FUNCTION: u8 = 32;
    pub const KNOWN: u8 = SHIFT | CONTROL | OPTION | COMMAND | CAPS_LOCK | FUNCTION;
}

pub mod pointer_buttons {
    pub const LEFT: u8 = 1;
    pub const RIGHT: u8 = 2;
    pub const OTHER: u8 = 4;
    pub const KNOWN: u8 = LEFT | RIGHT | OTHER;
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum ScrollPhase {
    None = 0,
    Began = 1,
    Changed = 2,
    Ended = 3,
    Cancelled = 4,
    MayBegin = 5,
}

impl ScrollPhase {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            0 => Ok(Self::None),
            1 => Ok(Self::Began),
            2 => Ok(Self::Changed),
            3 => Ok(Self::Ended),
            4 => Ok(Self::Cancelled),
            5 => Ok(Self::MayBegin),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum ScrollMomentum {
    None = 0,
    Began = 1,
    Changed = 2,
    Ended = 3,
}

impl ScrollMomentum {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            0 => Ok(Self::None),
            1 => Ok(Self::Began),
            2 => Ok(Self::Changed),
            3 => Ok(Self::Ended),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum InputMessage {
    FrameAck {
        id: u32,
        received: u64,
    },
    Key {
        code: u16,
        down: bool,
        modifiers: u8,
        sent: u64,
    },
    Pointer {
        x: u16,
        y: u16,
        buttons: u8,
        sent: u64,
        place: u32,
    },
    Click {
        button: u8,
        down: bool,
        count: u8,
        x: u16,
        y: u16,
        sent: u64,
        place: u32,
    },
    Scroll {
        dx: i32,
        dy: i32,
        lines: bool,
        phase: ScrollPhase,
        momentum: ScrollMomentum,
        sent: u64,
        place: u32,
    },
    LetGo,
    DraggedOut,
    TypedText {
        text: String,
        sent: u64,
    },
    SystemAction {
        action: SystemAction,
        sent: u64,
    },
    Paste {
        text: String,
        code: u16,
        down: bool,
        modifiers: u8,
        sent: u64,
    },
    Unlock {
        text: Password,
        sent: u64,
    },
    Clipboard(String),
}

/// A password on its way to a lock screen: overwritten where it lies once it is done with, and never printed. What
/// QUIC and Wayland copy of it on the way isn't.
#[derive(Clone, PartialEq, Eq)]
pub struct Password(String);

impl From<String> for Password {
    fn from(text: String) -> Self {
        Self(text)
    }
}

impl std::ops::Deref for Password {
    type Target = str;

    fn deref(&self) -> &str {
        &self.0
    }
}

impl std::fmt::Debug for Password {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("a password")
    }
}

impl Drop for Password {
    fn drop(&mut self) {
        wipe(&mut self.0);
    }
}

/// Overwrites a password where it lies before it is given back, and what was taken back of it past its end.
pub fn wipe(password: &mut String) {
    let mut bytes = std::mem::take(password).into_bytes();
    bytes.resize(bytes.capacity(), 0);
    wipe_bytes(&mut bytes);
}

pub fn wipe_bytes(bytes: &mut [u8]) {
    for byte in bytes {
        // SAFETY: it is a byte of a slice this holds alone. A plain write to what is given back next may be left out.
        unsafe { std::ptr::write_volatile(byte, 0) };
    }
}

impl InputMessage {
    /// When the viewer queued it, on the viewer's clock.
    pub fn sent(&self) -> Option<u64> {
        match self {
            Self::Key { sent, .. }
            | Self::Pointer { sent, .. }
            | Self::Click { sent, .. }
            | Self::Scroll { sent, .. }
            | Self::TypedText { sent, .. }
            | Self::SystemAction { sent, .. }
            | Self::Paste { sent, .. }
            | Self::Unlock { sent, .. } => Some(*sent),
            Self::FrameAck { .. } | Self::LetGo | Self::DraggedOut | Self::Clipboard(_) => None,
        }
    }

    /// Whether it lets go of something held, or ends a scroll.
    pub fn releases(&self) -> bool {
        match self {
            Self::Key { down, .. } | Self::Click { down, .. } => !down,
            Self::Scroll { phase, momentum, .. } => {
                matches!(phase, ScrollPhase::Ended | ScrollPhase::Cancelled) || *momentum == ScrollMomentum::Ended
            }
            _ => false,
        }
    }

    pub fn stamp(self, now: u64) -> Self {
        match self {
            Self::Key {
                code,
                down,
                modifiers,
                ..
            } => Self::Key {
                code,
                down,
                modifiers,
                sent: now,
            },
            Self::Pointer {
                x,
                y,
                buttons,
                place,
                ..
            } => Self::Pointer {
                x,
                y,
                buttons,
                sent: now,
                place,
            },
            Self::Click {
                button,
                down,
                count,
                x,
                y,
                place,
                ..
            } => Self::Click {
                button,
                down,
                count,
                x,
                y,
                sent: now,
                place,
            },
            Self::Scroll {
                dx,
                dy,
                lines,
                phase,
                momentum,
                place,
                ..
            } => Self::Scroll {
                dx,
                dy,
                lines,
                phase,
                momentum,
                sent: now,
                place,
            },
            Self::TypedText { text, .. } => Self::TypedText { text, sent: now },
            Self::SystemAction { action, .. } => Self::SystemAction { action, sent: now },
            Self::Paste {
                text,
                code,
                down,
                modifiers,
                ..
            } => Self::Paste {
                text,
                code,
                down,
                modifiers,
                sent: now,
            },
            Self::Unlock { text, .. } => Self::Unlock { text, sent: now },
            other => other,
        }
    }

    pub fn encode(&self) -> Vec<u8> {
        match self {
            Self::FrameAck { id, received } => {
                let mut w = Writer::new(1, 28);
                w.u32(*id);
                w.u64(*received);
                w.u64(0);
                w.u64(0);
                w.finish()
            }
            Self::Key {
                code,
                down,
                modifiers,
                sent,
            } => {
                let mut w = Writer::new(2, 12);
                w.u16(*code);
                w.flag(*down);
                w.u8(*modifiers);
                w.u64(*sent);
                w.finish()
            }
            Self::Pointer {
                x,
                y,
                buttons,
                sent,
                place,
            } => {
                let mut w = Writer::new(3, 17);
                w.u16(*x);
                w.u16(*y);
                w.u8(*buttons);
                w.u64(*sent);
                w.u32(*place);
                w.finish()
            }
            Self::Click {
                button,
                down,
                count,
                x,
                y,
                sent,
                place,
            } => {
                let mut w = Writer::new(4, 19);
                w.u8(*button);
                w.flag(*down);
                w.u8(*count);
                w.u16(*x);
                w.u16(*y);
                w.u64(*sent);
                w.u32(*place);
                w.finish()
            }
            Self::Scroll {
                dx,
                dy,
                lines,
                phase,
                momentum,
                sent,
                place,
            } => {
                let mut w = Writer::new(5, 23);
                w.i32(*dx);
                w.i32(*dy);
                w.flag(*lines);
                w.u8(*phase as u8);
                w.u8(*momentum as u8);
                w.u64(*sent);
                w.u32(*place);
                w.finish()
            }
            Self::LetGo => Writer::new(6, 0).finish(),
            Self::DraggedOut => Writer::new(7, 0).finish(),
            Self::TypedText { text, sent } => {
                let mut w = Writer::new(8, 2 + text.len() + 8);
                w.u16(text.len() as u16);
                w.bytes(text.as_bytes());
                w.u64(*sent);
                w.finish()
            }
            Self::SystemAction { action, sent } => {
                let mut w = Writer::new(9, 9);
                w.u8(*action as u8);
                w.u64(*sent);
                w.finish()
            }
            Self::Paste {
                text,
                code,
                down,
                modifiers,
                sent,
            } => {
                let mut w = Writer::new(10, 4 + text.len() + 12);
                w.u32(text.len() as u32);
                w.bytes(text.as_bytes());
                w.u16(*code);
                w.flag(*down);
                w.u8(*modifiers);
                w.u64(*sent);
                w.finish()
            }
            Self::Unlock { text, sent } => {
                let mut w = Writer::new(11, 2 + text.len() + 8);
                w.u16(text.len() as u16);
                w.bytes(text.as_bytes());
                w.u64(*sent);
                w.finish()
            }
            Self::Clipboard(text) => encode_clipboard(text),
        }
    }

    pub fn decode(kind: u8, body: &[u8]) -> Result<Self, WireError> {
        let mut r = Reader::new(body);
        let msg = match kind {
            1 => {
                let id = r.u32()?;
                let received = r.u64()?;
                let r1 = r.u64()?;
                let r2 = r.u64()?;
                if r1 != 0 || r2 != 0 {
                    return Err(WireError::UnknownValue);
                }
                Self::FrameAck { id, received }
            }
            2 => {
                let code = r.u16()?;
                let down = r.flag()?;
                let mods = r.u8()?;
                let sent = r.u64()?;
                if mods & !modifiers::KNOWN != 0 {
                    return Err(WireError::UnknownValue);
                }
                Self::Key {
                    code,
                    down,
                    modifiers: mods,
                    sent,
                }
            }
            3 => {
                let x = r.u16()?;
                let y = r.u16()?;
                let buttons = r.u8()?;
                let sent = r.u64()?;
                let place = r.u32()?;
                if buttons & !pointer_buttons::KNOWN != 0 {
                    return Err(WireError::UnknownValue);
                }
                Self::Pointer {
                    x,
                    y,
                    buttons,
                    sent,
                    place,
                }
            }
            4 => {
                let button = r.u8()?;
                let down = r.flag()?;
                let count = r.u8()?;
                let x = r.u16()?;
                let y = r.u16()?;
                let sent = r.u64()?;
                let place = r.u32()?;
                if button > 31 || count == 0 {
                    return Err(WireError::UnknownValue);
                }
                Self::Click {
                    button,
                    down,
                    count,
                    x,
                    y,
                    sent,
                    place,
                }
            }
            5 => {
                let dx = r.i32()?;
                let dy = r.i32()?;
                let lines = r.flag()?;
                let phase = ScrollPhase::from_u8(r.u8()?)?;
                let momentum = ScrollMomentum::from_u8(r.u8()?)?;
                let sent = r.u64()?;
                let place = r.u32()?;
                Self::Scroll {
                    dx,
                    dy,
                    lines,
                    phase,
                    momentum,
                    sent,
                    place,
                }
            }
            6 => Self::LetGo,
            7 => Self::DraggedOut,
            8 => {
                let len = r.u16()? as usize;
                if len > TYPED_TEXT_MAX_BYTES {
                    return Err(WireError::TooLong(len));
                }
                let raw = r.bytes(len)?;
                let text = std::str::from_utf8(raw).map_err(|_| WireError::NotText)?;
                if text.is_empty() {
                    return Err(WireError::UnknownValue);
                }
                if !text
                    .chars()
                    .all(|c| (c as u32) >= 0x20 && !(0x7F..=0x9F).contains(&(c as u32)))
                {
                    return Err(WireError::NotText);
                }
                let sent = r.u64()?;
                Self::TypedText {
                    text: text.to_owned(),
                    sent,
                }
            }
            9 => {
                let action = SystemAction::from_u8(r.u8()?)?;
                let sent = r.u64()?;
                Self::SystemAction { action, sent }
            }
            10 => {
                let text = decode_clipboard(&mut r)?;
                let code = r.u16()?;
                let down = r.flag()?;
                let mods = r.u8()?;
                let sent = r.u64()?;
                if mods & !modifiers::KNOWN != 0 || !down || (mods & modifiers::COMMAND == 0) {
                    return Err(WireError::UnknownValue);
                }
                Self::Paste {
                    text,
                    code,
                    down,
                    modifiers: mods,
                    sent,
                }
            }
            11 => {
                let len = r.u16()? as usize;
                if len > TYPED_TEXT_MAX_BYTES {
                    return Err(WireError::TooLong(len));
                }
                let raw = r.bytes(len)?;
                let text = std::str::from_utf8(raw).map_err(|_| WireError::NotText)?;
                if text.is_empty() {
                    return Err(WireError::UnknownValue);
                }
                if !text
                    .chars()
                    .all(|c| (c as u32) >= 0x20 && !(0x7F..=0x9F).contains(&(c as u32)))
                {
                    return Err(WireError::NotText);
                }
                let sent = r.u64()?;
                Self::Unlock {
                    text: text.to_owned().into(),
                    sent,
                }
            }
            32 => Self::Clipboard(decode_clipboard(&mut r)?),
            other => return Err(WireError::UnknownKind(other)),
        };
        r.finish()?;
        Ok(msg)
    }
}

// ============================================================================
// Video Lane (Lane 3)
// ============================================================================

pub mod frame_flags {
    pub const KEY_FRAME: u8 = 1;
    pub const SHARPENING: u8 = 2;
    pub const KNOWN: u8 = KEY_FRAME | SHARPENING;
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct VideoFrame {
    pub id: u32,
    pub generation: u32,
    pub flags: u8,
    pub qp: u8,
    pub captured_at: u64,
    pub encoded_at: u64,
    pub parameter_sets: Vec<Vec<u8>>,
    pub units: Vec<u8>,
}

impl VideoFrame {
    pub fn is_key_frame(&self) -> bool {
        self.flags & frame_flags::KEY_FRAME != 0
    }

    pub fn encode(&self) -> Vec<u8> {
        let ps_size: usize = self.parameter_sets.iter().map(|s| 2 + s.len()).sum();
        let mut w = Writer::new(1, 27 + ps_size + self.units.len());
        w.u32(self.id);
        w.u32(self.generation);
        w.u8(self.flags);
        w.u8(self.qp);
        w.u64(self.captured_at);
        w.u64(self.encoded_at);
        w.u8(self.parameter_sets.len() as u8);
        for ps in &self.parameter_sets {
            w.u16(ps.len() as u16);
            w.bytes(ps);
        }
        w.bytes(&self.units);
        w.finish()
    }

    pub fn decode(kind: u8, body: &[u8]) -> Result<Self, WireError> {
        if kind != 1 {
            return Err(WireError::UnknownKind(kind));
        }
        let mut r = Reader::new(body);
        let id = r.u32()?;
        let generation = r.u32()?;
        let flags = r.u8()?;
        let qp = r.u8()?;
        if flags & !frame_flags::KNOWN != 0 || qp > 51 {
            return Err(WireError::UnknownValue);
        }
        let captured_at = r.u64()?;
        let encoded_at = r.u64()?;
        let ps_count = r.u8()? as usize;
        let mut parameter_sets = Vec::with_capacity(ps_count);
        for _ in 0..ps_count {
            let len = r.u16()? as usize;
            parameter_sets.push(r.bytes(len)?.to_vec());
        }
        if !parameter_sets.is_empty() && (flags & frame_flags::KEY_FRAME == 0) {
            return Err(WireError::UnknownValue);
        }
        let units = r.rest().to_vec();
        r.finish()?;
        Ok(Self {
            id,
            generation,
            flags,
            qp,
            captured_at,
            encoded_at,
            parameter_sets,
            units,
        })
    }
}

// ============================================================================
// File Side Lane (Lane 5)
// ============================================================================

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FileOutcome {
    Saved = 1,
    Opened = 2,
    Dropped = 3,
    OnClipboard = 4,
    Shown = 5,
}

impl FileOutcome {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::Saved),
            2 => Ok(Self::Opened),
            3 => Ok(Self::Dropped),
            4 => Ok(Self::OnClipboard),
            5 => Ok(Self::Shown),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FileRefusal {
    NotAllowed = 1,
    Locked = 2,
    NoRoom = 3,
    CantUseFolder = 4,
    TooManyItems = 5,
    Gone = 6,
}

impl FileRefusal {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::NotAllowed),
            2 => Ok(Self::Locked),
            3 => Ok(Self::NoRoom),
            4 => Ok(Self::CantUseFolder),
            5 => Ok(Self::TooManyItems),
            6 => Ok(Self::Gone),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FileFailure {
    Cancelled = 1,
    CouldntRead = 2,
    CouldntWrite = 3,
    NoRoom = 4,
    BadEntry = 5,
}

impl FileFailure {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::Cancelled),
            2 => Ok(Self::CouldntRead),
            3 => Ok(Self::CouldntWrite),
            4 => Ok(Self::NoRoom),
            5 => Ok(Self::BadEntry),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FileMethod {
    Lzfse = 1,
    Lzma = 2,
}

impl FileMethod {
    fn from_u8(v: u8) -> Result<Self, WireError> {
        match v {
            1 => Ok(Self::Lzfse),
            2 => Ok(Self::Lzma),
            _ => Err(WireError::UnknownValue),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum FileItem {
    File { size: u64, runs: bool },
    Folder,
    Link { up: u8, path: Vec<String> },
}

/// What a transfer is, as its first message says it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FileOffer {
    pub purpose: FilePurpose,
    /// Where the files were dropped, for those dropped.
    pub x: u16,
    pub y: u16,
    pub items: u32,
    pub bytes: u64,
    pub name: String,
}

impl FileOffer {
    fn encode(&self, kind: u8) -> Vec<u8> {
        let mut w = Writer::new(kind, 18 + self.name.len());
        w.u8(self.purpose as u8);
        w.u16(self.x);
        w.u16(self.y);
        w.u32(self.items);
        w.u64(self.bytes);
        w.text(&self.name);
        w.finish()
    }

    fn decode(r: &mut Reader) -> Result<Self, WireError> {
        let offer = Self {
            purpose: FilePurpose::from_u8(r.u8()?)?,
            x: r.u16()?,
            y: r.u16()?,
            items: r.u32()?,
            bytes: r.u64()?,
            name: r.text()?,
        };
        let counted = match offer.purpose {
            FilePurpose::PastedPicture => offer.items == 1,
            _ => (1..=FILE_OFFER_MAX_ITEMS).contains(&offer.items),
        };
        if !counted || (offer.purpose != FilePurpose::Dropped && (offer.x, offer.y) != (0, 0)) {
            return Err(WireError::UnknownValue);
        }
        Ok(offer)
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum FileMessage {
    Offer(FileOffer),
    Accept,
    Refuse(FileRefusal),
    Entry {
        path: Vec<String>,
        changed: u64,
        item: FileItem,
    },
    Data(Vec<u8>),
    Done,
    Landed {
        outcome: FileOutcome,
        name: String,
    },
    Failed(FileFailure),
    Fetch {
        id: u32,
    },
    Credit {
        bytes: u32,
    },
    Packed(Vec<u8>),
    Block {
        method: FileMethod,
        unpacked: u32,
        packed: u32,
    },
    Resume(FileOffer),
    Held {
        item: u32,
        offset: u64,
        digest: [u8; 32],
    },
    From {
        offset: u64,
    },
}

impl FileMessage {
    /// The bytes of credit a message takes: those that carry files cost what they are on the lane, what a block holds
    /// nothing more.
    pub fn cost(&self) -> usize {
        match self {
            Self::Data(bytes) | Self::Packed(bytes) => HEADER_SIZE + bytes.len(),
            Self::Entry { .. } | Self::Block { .. } => self.encode().len(),
            _ => 0,
        }
    }

    /// The entries and data an unpacked block holds. Data that follows data is made one, however long, so a block of
    /// tiny pieces isn't a write for each.
    pub fn in_block(mut bytes: &[u8]) -> Result<Vec<Self>, WireError> {
        let mut messages = Vec::new();
        while !bytes.is_empty() {
            let (header, rest) = bytes.split_first_chunk().ok_or(WireError::Truncated)?;
            let (length, kind) = decode_header(*header, FILE_DATA_MAX_BYTES)?;
            let (body, rest) = rest.split_at_checked(length).ok_or(WireError::Truncated)?;
            bytes = rest;
            match (Self::decode(kind, body)?, messages.last_mut()) {
                (Self::Data(more), Some(Self::Data(run))) => run.extend(more),
                (message @ (Self::Data(_) | Self::Entry { .. }), _) => messages.push(message),
                _ => return Err(WireError::UnknownKind(kind)),
            }
        }
        Ok(messages)
    }

    pub fn encode(&self) -> Vec<u8> {
        match self {
            Self::Offer(offer) => offer.encode(1),
            Self::Accept => Writer::new(2, 0).finish(),
            Self::Refuse(r) => {
                let mut w = Writer::new(3, 1);
                w.u8(*r as u8);
                w.finish()
            }
            Self::Entry {
                path,
                changed,
                item,
            } => {
                let mut w = Writer::new(4, 64);
                match item {
                    FileItem::File { size, runs } => {
                        w.u8(1);
                        w.flag(*runs);
                        w.u64(*changed);
                        w.u64(*size);
                        w.wire_path(path);
                    }
                    FileItem::Folder => {
                        w.u8(2);
                        w.flag(false);
                        w.u64(*changed);
                        w.u64(0);
                        w.wire_path(path);
                    }
                    FileItem::Link { up, path: target } => {
                        w.u8(3);
                        w.flag(false);
                        w.u64(*changed);
                        w.u64(0);
                        w.wire_path(path);
                        w.u8(*up);
                        w.wire_path(target);
                    }
                }
                w.finish()
            }
            Self::Data(data) => {
                let mut w = Writer::new(5, data.len());
                w.bytes(data);
                w.finish()
            }
            Self::Done => Writer::new(6, 0).finish(),
            Self::Landed { outcome, name } => {
                let mut w = Writer::new(7, 2 + name.len());
                w.u8(*outcome as u8);
                w.text(name);
                w.finish()
            }
            Self::Failed(f) => {
                let mut w = Writer::new(8, 1);
                w.u8(*f as u8);
                w.finish()
            }
            Self::Fetch { id } => {
                let mut w = Writer::new(9, 4);
                w.u32(*id);
                w.finish()
            }
            Self::Credit { bytes } => {
                let mut w = Writer::new(10, 4);
                w.u32(*bytes);
                w.finish()
            }
            Self::Packed(data) => {
                let mut w = Writer::new(11, data.len());
                w.bytes(data);
                w.finish()
            }
            Self::Block {
                method,
                unpacked,
                packed,
            } => {
                let mut w = Writer::new(12, 9);
                w.u8(*method as u8);
                w.u32(*unpacked);
                w.u32(*packed);
                w.finish()
            }
            Self::Resume(offer) => offer.encode(13),
            Self::Held {
                item,
                offset,
                digest,
            } => {
                let mut w = Writer::new(14, 44);
                w.u32(*item);
                w.u64(*offset);
                w.bytes(digest);
                w.finish()
            }
            Self::From { offset } => {
                let mut w = Writer::new(15, 8);
                w.u64(*offset);
                w.finish()
            }
        }
    }

    pub fn decode(kind: u8, body: &[u8]) -> Result<Self, WireError> {
        let mut r = Reader::new(body);
        let msg = match kind {
            1 => Self::Offer(FileOffer::decode(&mut r)?),
            2 => Self::Accept,
            3 => Self::Refuse(FileRefusal::from_u8(r.u8()?)?),
            4 => {
                let what = r.u8()?;
                let runs = r.flag()?;
                let changed = r.u64()?;
                let size = r.u64()?;
                let path = r.wire_path()?;
                let item = match what {
                    1 => FileItem::File { size, runs },
                    2 if !runs && size == 0 => FileItem::Folder,
                    3 if !runs && size == 0 => {
                        let up = r.u8()?;
                        let target = r.wire_path()?;
                        // It climbs from its own folder, at most to the one the transfer lands in.
                        if usize::from(up) >= path.len() {
                            return Err(WireError::UnknownValue);
                        }
                        FileItem::Link { up, path: target }
                    }
                    _ => return Err(WireError::UnknownValue),
                };
                Self::Entry {
                    path,
                    changed,
                    item,
                }
            }
            5 => {
                let data = r.rest().to_vec();
                if data.is_empty() || data.len() > FILE_DATA_MAX_BYTES {
                    return Err(WireError::UnknownValue);
                }
                Self::Data(data)
            }
            6 => Self::Done,
            7 => Self::Landed {
                outcome: FileOutcome::from_u8(r.u8()?)?,
                name: r.text()?,
            },
            8 => Self::Failed(FileFailure::from_u8(r.u8()?)?),
            9 => match r.u32()? {
                0 => return Err(WireError::UnknownValue),
                id => Self::Fetch { id },
            },
            10 => {
                let bytes = r.u32()?;
                if bytes == 0 || bytes as usize > FILE_CREDIT_WINDOW {
                    return Err(WireError::UnknownValue);
                }
                Self::Credit { bytes }
            }
            11 => {
                let data = r.rest().to_vec();
                if data.is_empty() || data.len() > FILE_DATA_MAX_BYTES {
                    return Err(WireError::UnknownValue);
                }
                Self::Packed(data)
            }
            12 => {
                let method = FileMethod::from_u8(r.u8()?)?;
                let unpacked = r.u32()?;
                let packed = r.u32()?;
                if (unpacked as usize) < HEADER_SIZE + 1
                    || (unpacked as usize) > FILE_BLOCK_MAX_UNPACKED
                    || packed == 0
                    || packed >= unpacked
                {
                    return Err(WireError::UnknownValue);
                }
                Self::Block {
                    method,
                    unpacked,
                    packed,
                }
            }
            13 => {
                let offer = FileOffer::decode(&mut r)?;
                if offer.purpose == FilePurpose::Dragged {
                    return Err(WireError::UnknownValue);
                }
                Self::Resume(offer)
            }
            14 => Self::Held {
                item: r.u32()?,
                offset: r.u64()?,
                digest: r.bytes32()?,
            },
            15 => Self::From { offset: r.u64()? },
            other => return Err(WireError::UnknownKind(other)),
        };
        r.finish()?;
        Ok(msg)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::path::PathBuf;

    fn fixture_in(version: &str, name: &str) -> Vec<u8> {
        let mut p = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
        p.push(format!("../Tests/EchoWireTests/Fixtures/{version}"));
        p.push(name);
        std::fs::read(&p).unwrap_or_else(|e| panic!("failed reading fixture {}: {e}", p.display()))
    }

    #[test]
    fn a_datagram_of_sound_is_its_header_and_its_opus_and_one_with_none_is_the_quiet_mark() {
        let packet = SoundPacket { epoch: 5, run: 2, sequence: 9, first_sample: 0x0102, opus: vec![7] };
        let bytes = packet.encode();
        assert_eq!(bytes, [1, 5, 0, 0, 0, 2, 0, 0, 0, 9, 0, 0, 0, 2, 1, 0, 0, 0, 0, 0, 0, 7]);
        assert_eq!(SoundPacket::decode(&bytes), Ok(packet.clone()));
        let quiet = SoundPacket { opus: Vec::new(), ..packet };
        assert!(quiet.is_quiet() && quiet.encode()[0] == 2);
        assert_eq!(SoundPacket::decode(&quiet.encode()), Ok(quiet));
    }

    #[test]
    fn a_datagram_that_isnt_sound_is_refused() {
        let header = [1, 5, 0, 0, 0, 2, 0, 0, 0, 9, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        let with = |at: usize, byte: u8, opus: &[u8]| {
            let mut bytes = [&header[..], opus].concat();
            bytes[at] = byte;
            SoundPacket::decode(&bytes)
        };
        assert_eq!(with(0, 1, &[]), Err(WireError::UnknownValue), "sound with no sound");
        assert_eq!(with(0, 2, &[7]), Err(WireError::UnknownValue), "a quiet mark with some");
        assert_eq!(with(0, 3, &[7]), Err(WireError::UnknownKind(3)));
        assert_eq!(with(1, 0, &[7]), Err(WireError::UnknownValue), "of no setup");
        assert_eq!(with(5, 0, &[7]), Err(WireError::UnknownValue), "of no run");
        assert_eq!(SoundPacket::decode(&header[..20]), Err(WireError::Truncated));
        assert_eq!(with(0, 1, &[0; SOUND_OPUS_MAX]).map(|packet| packet.opus.len()), Ok(SOUND_OPUS_MAX));
        assert_eq!(with(0, 1, &[0; SOUND_OPUS_MAX + 1]), Err(WireError::TooLong(1001)));
    }

    #[test]
    fn a_profile_costs_no_more_only_with_fewer_bits_in_no_more_packets() {
        assert!(SoundProfile::PoorPath.costs_no_more_than(SoundProfile::Tailnet));
        assert!(SoundProfile::Tailnet.costs_no_more_than(SoundProfile::Tailnet));
        assert!(!SoundProfile::Local.costs_no_more_than(SoundProfile::Tailnet));
    }

    fn roundtrip_control(name: &str) -> ControlMessage {
        let bytes = fixture_in("v5", name);
        let hdr: [u8; 5] = bytes[0..5].try_into().unwrap();
        let (len, kind) = decode_header(hdr, Lane::Control.max_body_len()).unwrap();
        assert_eq!(len, bytes.len() - 5, "length mismatch in {name}");
        let msg = ControlMessage::decode(kind, &bytes[5..])
            .unwrap_or_else(|e| panic!("failed decoding {name} (kind {kind}): {e}"));
        assert_eq!(msg.encode(), bytes, "re-encode mismatch in {name}");
        msg
    }

    fn roundtrip_input(name: &str) -> InputMessage {
        let bytes = fixture_in("v5", name);
        let hdr: [u8; 5] = bytes[0..5].try_into().unwrap();
        let (len, kind) = decode_header(hdr, Lane::Input.max_body_len()).unwrap();
        assert_eq!(len, bytes.len() - 5, "length mismatch in {name}");
        let msg = InputMessage::decode(kind, &bytes[5..])
            .unwrap_or_else(|e| panic!("failed decoding {name} (kind {kind}): {e}"));
        assert_eq!(msg.encode(), bytes, "re-encode mismatch in {name}");
        msg
    }

    fn roundtrip_file(name: &str) -> FileMessage {
        let bytes = fixture_in("v5", name);
        let hdr: [u8; 5] = bytes[0..5].try_into().unwrap();
        let (len, kind) = decode_header(hdr, Lane::File.max_body_len()).unwrap();
        assert_eq!(len, bytes.len() - 5, "length mismatch in {name}");
        let msg = FileMessage::decode(kind, &bytes[5..])
            .unwrap_or_else(|e| panic!("failed decoding {name} (kind {kind}): {e}"));
        assert_eq!(msg.encode(), bytes, "re-encode mismatch in {name}");
        msg
    }

    fn fixture_invite() -> Invite {
        let route = TailnetRoute {
            kind: TailnetRouteKind::Ipv4,
            bytes: vec![100, 101, 102, 103],
        };
        let key: [u8; 32] = std::array::from_fn(|i| i as u8);
        let secret: [u8; INVITE_SECRET_SIZE] = std::array::from_fn(|i| 0x20 + i as u8);
        Invite::new(key, secret, "Studio", Some("studio.local"), Some(route)).unwrap()
    }

    #[test]
    fn invite_fixtures_roundtrip() {
        for name in ["invite", "invite-bare", "invite-longest"] {
            let bytes = fixture_in("invite", &format!("{name}.bin"));
            let text = String::from_utf8(fixture_in("invite", &format!("{name}.txt"))).unwrap();
            let invite = Invite::decode(&bytes).unwrap_or_else(|e| panic!("decoding {name}: {e}"));
            assert_eq!(invite.encode(), bytes, "{name}");
            assert_eq!(invite.text(), text, "{name}");
            assert_eq!(Invite::from_text(&text).as_ref(), Ok(&invite), "{name}");
        }
        assert_eq!(fixture_invite().encode(), fixture_in("invite", "invite.bin"));
        assert_eq!(fixture_invite().address().as_deref(), Some("studio.local"));

        let bare = Invite::decode(&fixture_in("invite", "invite-bare.bin")).unwrap();
        assert_eq!((bare.host.as_deref(), bare.route.as_ref(), bare.address()), (None, None, None));

        let longest = Invite::decode(&fixture_in("invite", "invite-longest.bin")).unwrap();
        assert_eq!(longest.text().len(), INVITE_TEXT_MAX);
    }

    #[test]
    fn invite_name_is_cut_to_what_the_code_holds() {
        let fixture = fixture_invite();
        let long = "é".repeat(200);
        let invite = Invite::new(fixture.key, fixture.secret, &long, fixture.host.as_deref(), fixture.route).unwrap();
        assert!(invite.text().len() <= INVITE_TEXT_MAX);
        assert_eq!(invite.encode().len(), 155);
        assert!(invite.name.chars().all(|c| c == 'é'));
        assert_eq!(Invite::from_text(&invite.text()), Ok(invite));
    }

    #[test]
    fn invite_takes_a_local_host_and_an_address_only() {
        let fixture = fixture_invite();
        let make = |host: Option<&str>, route: Option<TailnetRoute>| {
            Invite::new(fixture.key, fixture.secret, "Studio", host, route)
        };
        for host in ["studio", "studio.lan", "a.studio.local", "-studio.local", "studio-.local", ".local", "stu_dio.local"] {
            assert_eq!(make(Some(host), None), None, "{host}");
        }
        let named = TailnetRoute {
            kind: TailnetRouteKind::Name,
            bytes: b"studio.tail.ts.net".to_vec(),
        };
        assert_eq!(make(None, Some(named)), None);
        assert!(make(Some("Studio-2.local"), None).is_some());
    }

    #[test]
    fn invite_text_that_is_not_a_codes_line_is_not_echo() {
        let text = fixture_invite().text();
        let padded = format!("{text}=");
        let other = text.replacen("ECHO ", "echo ", 1);
        let plus = text.replacen('A', "+", 1);
        let long = format!("{text}{}", "A".repeat(INVITE_TEXT_MAX));
        for line in [padded.as_str(), other.as_str(), plus.as_str(), long.as_str(), "https://example.com"] {
            assert_eq!(Invite::from_text(line), Err(WireError::NotEcho), "{line}");
        }
        let mut later = fixture_invite().encode();
        later[0] = 2;
        assert_eq!(Invite::decode(&later), Err(WireError::OtherVersion(2)));
        let mut more = fixture_invite().encode();
        more.push(0);
        assert_eq!(Invite::decode(&more), Err(WireError::Leftover(1)));
    }

    #[test]
    fn older_versions_report_other_version() {
        for (ver, expected) in [("v3", 3u16), ("v4", 4u16)] {
            for name in ["control-hello.bin", "control-welcome.bin"] {
                let bytes = fixture_in(ver, name);
                let hdr: [u8; 5] = bytes[0..5].try_into().unwrap();
                let (_, kind) = decode_header(hdr, Lane::Control.max_body_len()).unwrap();
                assert_eq!(
                    ControlMessage::decode(kind, &bytes[5..]),
                    Err(WireError::OtherVersion(expected)),
                    "{ver}/{name}"
                );
            }
        }
    }

    #[test]
    fn all_v5_lane_fixtures_roundtrip() {
        let mut dir = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
        dir.push("../Tests/EchoWireTests/Fixtures/v5");
        let mut count = 0usize;
        for entry in std::fs::read_dir(&dir).unwrap() {
            let name = entry.unwrap().file_name().to_string_lossy().into_owned();
            if !name.ends_with(".bin") || name.starts_with("datagram-") {
                continue;
            }
            if name.starts_with("control-") {
                roundtrip_control(&name);
            } else if name.starts_with("input-") {
                roundtrip_input(&name);
            } else if name.starts_with("file-") {
                roundtrip_file(&name);
            } else if name == "video-frame.bin" {
                let bytes = fixture_in("v5", &name);
                let hdr: [u8; 5] = bytes[0..5].try_into().unwrap();
                let (len, kind) = decode_header(hdr, Lane::Video.max_body_len()).unwrap();
                assert_eq!(len, bytes.len() - 5);
                let frame = VideoFrame::decode(kind, &bytes[5..]).unwrap();
                assert_eq!(frame.id, 42);
                assert_eq!(frame.generation, 7);
                assert!(frame.is_key_frame());
                assert_eq!(frame.parameter_sets.len(), 2);
                assert_eq!(frame.encode(), bytes);
            } else {
                panic!("unhandled v5 fixture: {name}");
            }
            count += 1;
        }
        assert!(count >= 60, "expected >= 60 v5 fixtures, checked {count}");
    }

    // Writing checks nothing, so a message no Echo sends can be made here.
    fn read_back(message: FileMessage) -> Result<FileMessage, WireError> {
        let bytes = message.encode();
        FileMessage::decode(bytes[4], &bytes[HEADER_SIZE..])
    }

    #[test]
    fn a_link_climbs_no_higher_than_the_folder_the_transfer_lands_in() {
        let link = |up| FileMessage::Entry {
            path: vec!["project".to_owned(), "docs".to_owned(), "latest".to_owned()],
            changed: 0,
            item: FileItem::Link { up, path: vec!["notes".to_owned()] },
        };
        assert_eq!(read_back(link(2)), Ok(link(2)));
        assert_eq!(read_back(link(3)), Err(WireError::UnknownValue));
    }

    #[test]
    fn an_offer_counts_what_it_may_and_says_a_place_only_for_a_drop() {
        let offer = |purpose, (x, y), items| FileOffer { purpose, x, y, items, bytes: 5, name: "a".to_owned() };
        for (purpose, place, items, good) in [
            (FilePurpose::Dropped, (9, 9), 1, true),
            (FilePurpose::Kept, (0, 0), FILE_OFFER_MAX_ITEMS, true),
            (FilePurpose::PastedPicture, (0, 0), 1, true),
            (FilePurpose::Kept, (0, 0), 0, false),
            (FilePurpose::Kept, (0, 0), FILE_OFFER_MAX_ITEMS + 1, false),
            (FilePurpose::PastedPicture, (0, 0), 2, false),
            (FilePurpose::Kept, (9, 0), 1, false),
            (FilePurpose::Kept, (0, 9), 1, false),
        ] {
            let offer = offer(purpose, place, items);
            assert_eq!(read_back(FileMessage::Offer(offer.clone())).is_ok(), good, "{offer:?}");
            assert_eq!(read_back(FileMessage::Resume(offer.clone())).is_ok(), good, "{offer:?} taken up again");
        }
        assert!(read_back(FileMessage::Offer(offer(FilePurpose::Dragged, (0, 0), 1))).is_ok());
        assert!(read_back(FileMessage::Resume(offer(FilePurpose::Dragged, (0, 0), 1))).is_err());
    }

    #[test]
    fn nothing_is_fetched_by_the_number_none_has() {
        assert_eq!(read_back(FileMessage::Fetch { id: 0 }), Err(WireError::UnknownValue));
        assert!(read_back(FileMessage::Fetch { id: 1 }).is_ok());
    }
}
