//! The GPU's HEVC encoder, 4:4:4 with no reordering, through system FFmpeg (`csrc/hevc_encode.c`). It gives each
//! picture as Echo's wire carries it: the parameter sets apart, and the NAL units each after its 4-byte length.

use anyhow::{Result, bail};
use std::ffi::c_void;

unsafe extern "C" {
    fn echo_hevc_enc_create(
        src_w: i32,
        src_h: i32,
        src_format: i32,
        dst_w: i32,
        dst_h: i32,
        qp: i32,
    ) -> *mut c_void;
    fn echo_hevc_enc_encode(
        enc: *mut c_void,
        pixels: *const u8,
        stride: i32,
        force_key: i32,
        out: *mut *const u8,
        out_len: *mut i32,
        is_key: *mut i32,
    ) -> i32;
    fn echo_hevc_enc_destroy(enc: *mut c_void);
}

/// How the screen's pixels are ordered in memory, in four bytes each or three.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PixelOrder {
    /// Blue, green, red, then a byte unused: `wl_shm`'s XRGB8888 and ARGB8888.
    Bgrx,
    /// Red, green, blue, then a byte unused: `wl_shm`'s XBGR8888 and ABGR8888.
    Rgbx,
    /// Red, green, blue: `wl_shm`'s BGR888, which wlroots copies as when the GPU reads its picture back that way.
    Rgb,
    /// Blue, green, red: `wl_shm`'s RGB888.
    Bgr,
}

impl PixelOrder {
    /// The bytes of one pixel.
    pub fn bytes(self) -> usize {
        match self {
            Self::Bgrx | Self::Rgbx => 4,
            Self::Rgb | Self::Bgr => 3,
        }
    }
}

/// One encoded picture.
pub struct Encoded {
    pub key: bool,
    /// HEVC's VPS, SPS and PPS, on key frames only.
    pub parameter_sets: Vec<Vec<u8>>,
    /// The other NAL units, each after its 4-byte big-endian length.
    pub units: Vec<u8>,
}

pub struct HevcEncoder {
    raw: *mut c_void,
    source: (u32, u32),
    order: PixelOrder,
}

// The encoder is used on the picture's thread alone.
unsafe impl Send for HevcEncoder {}

impl HevcEncoder {
    /// Makes an encoder for pictures of `source` pixels, sent at `size` pixels and one quantizer.
    pub fn new(source: (u32, u32), order: PixelOrder, size: (u32, u32), qp: u8) -> Result<Self> {
        let raw = unsafe {
            echo_hevc_enc_create(
                source.0 as i32,
                source.1 as i32,
                match order {
                    PixelOrder::Bgrx => 0,
                    PixelOrder::Rgbx => 1,
                    PixelOrder::Rgb => 2,
                    PixelOrder::Bgr => 3,
                },
                size.0 as i32,
                size.1 as i32,
                i32::from(qp),
            )
        };
        if raw.is_null() {
            bail!("the GPU's HEVC 4:4:4 encoder couldn't start at {}x{} (hevc_nvenc in FFmpeg)", size.0, size.1);
        }
        Ok(Self { raw, source, order })
    }

    /// How many bytes a pixel of what it is handed takes.
    pub fn pixel_bytes(&self) -> usize {
        self.order.bytes()
    }

    /// Encodes the part of a picture of `rows` rows that is the source's size and starts `origin` pixels across and
    /// down from the picture's top left, as the picture is seen. `stride` is the bytes from one row to the next, and
    /// `flipped` says the rows are stored bottom up. Nothing comes back when the encoder gave no picture.
    pub fn encode_part(
        &mut self,
        pixels: &[u8],
        stride: usize,
        rows: usize,
        origin: (usize, usize),
        flipped: bool,
        key: bool,
    ) -> Result<Option<Encoded>> {
        let (width, height) = (self.source.0 as usize, self.source.1 as usize);
        let each = self.order.bytes();
        if stride < (origin.0 + width) * each || rows < origin.1 + height || pixels.len() < stride * rows {
            bail!("the picture is smaller than its size says");
        }
        // The part's top row, where it is stored: a flipped picture's first row seen is its last row stored.
        let top = if flipped { rows - 1 - origin.1 } else { origin.1 };
        let first = unsafe { pixels.as_ptr().add(stride * top + origin.0 * each) };
        let step = if flipped { -(stride as i32) } else { stride as i32 };
        let mut out: *const u8 = std::ptr::null();
        let (mut length, mut is_key) = (0i32, 0i32);
        let made = unsafe {
            echo_hevc_enc_encode(self.raw, first, step, i32::from(key), &mut out, &mut length, &mut is_key)
        };
        if made < 0 {
            bail!("the encoder failed (code {made})");
        }
        if made == 0 || out.is_null() || length <= 0 {
            return Ok(None);
        }
        let annex_b = unsafe { std::slice::from_raw_parts(out, length as usize) };
        let (parameter_sets, units) = split_annex_b(annex_b);
        Ok(Some(Encoded {
            key: is_key != 0,
            parameter_sets,
            units,
        }))
    }
}

impl Drop for HevcEncoder {
    fn drop(&mut self) {
        unsafe { echo_hevc_enc_destroy(self.raw) };
    }
}

/// Splits an access unit written with start codes into its parameter sets and its other NAL units, each of those
/// after its 4-byte big-endian length. Access unit delimiters are left out, as VideoToolbox writes none.
fn split_annex_b(data: &[u8]) -> (Vec<Vec<u8>>, Vec<u8>) {
    const VPS: u8 = 32;
    const PPS: u8 = 34;
    const DELIMITER: u8 = 35;
    let mut parameter_sets = Vec::new();
    let mut units = Vec::with_capacity(data.len() + 16);
    let mut starts = Vec::new();
    let mut at = 0;
    while at + 3 <= data.len() {
        if data[at] == 0 && data[at + 1] == 0 && data[at + 2] == 1 {
            starts.push(at + 3);
            at += 3;
        } else {
            at += 1;
        }
    }
    for (index, &start) in starts.iter().enumerate() {
        // A unit ends where the next start code begins; the zero bytes before that code belong to the code.
        let mut end = starts.get(index + 1).map_or(data.len(), |next| next - 3);
        while end > start && data[end - 1] == 0 {
            end -= 1;
        }
        let unit = &data[start..end];
        let Some(&head) = unit.first() else { continue };
        match (head >> 1) & 0x3F {
            kind if (VPS..=PPS).contains(&kind) => parameter_sets.push(unit.to_vec()),
            DELIMITER => {}
            _ => {
                units.extend_from_slice(&(unit.len() as u32).to_be_bytes());
                units.extend_from_slice(unit);
            }
        }
    }
    (parameter_sets, units)
}

#[cfg(test)]
mod tests {
    use super::split_annex_b;

    #[test]
    fn an_access_unit_splits_into_parameter_sets_and_length_prefixed_units() {
        // VPS (type 32), SPS (33), PPS (34), a delimiter (35) and one slice (type 19), with both start code lengths.
        let data = [
            0, 0, 0, 1, 0x40, 0x01, 0xAA, //
            0, 0, 0, 1, 0x42, 0x01, 0xBB, //
            0, 0, 1, 0x44, 0x01, 0xCC, //
            0, 0, 0, 1, 0x46, 0x01, //
            0, 0, 0, 1, 0x26, 0x01, 0xDD, 0xEE,
        ];
        let (sets, units) = split_annex_b(&data);
        assert_eq!(sets, vec![vec![0x40, 0x01, 0xAA], vec![0x42, 0x01, 0xBB], vec![0x44, 0x01, 0xCC]]);
        assert_eq!(units, vec![0, 0, 0, 4, 0x26, 0x01, 0xDD, 0xEE]);
    }
}
