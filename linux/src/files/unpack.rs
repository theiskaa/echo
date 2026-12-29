//! One packed block as its slices arrive: `FileUnpacking`'s rules. The slices are the other device's, so nothing is
//! kept past the packed length its header named, nor unpacked past the unpacked one.

use crate::wire::{FileMessage, FileMethod};
use lzfse_rust::LzfseRingDecoder;
use lzma_rust2::XzReader;
use std::io::Read;

// The most memory an xz stream may ask for. A Mac's name a dictionary of 8 MiB at most, whatever the block's size
// (macOS 27), and the decoder needs a little beside it.
const XZ_MEMORY_KIB: u32 = 9 * 1024;

pub struct Unpacking {
    method: FileMethod,
    unpacked: usize,
    packed: usize,
    bytes: Vec<u8>,
}

impl Unpacking {
    pub fn new(method: FileMethod, unpacked: u32, packed: u32) -> Self {
        Self { method, unpacked: unpacked as usize, packed: packed as usize, bytes: Vec::new() }
    }

    /// Keeps the next slice: false when it passes the block's packed length.
    pub fn take(&mut self, slice: &[u8]) -> bool {
        let fits = slice.len() <= self.packed - self.bytes.len();
        if fits {
            self.bytes.extend_from_slice(slice);
        }
        fits
    }

    pub fn is_whole(&self) -> bool {
        self.bytes.len() == self.packed
    }

    /// The entries and data a whole block holds: none when it doesn't unpack to exactly its length, or its bytes
    /// aren't whole entries and data.
    pub fn messages(&self) -> Option<Vec<FileMessage>> {
        let mut out = Vec::with_capacity(self.unpacked);
        match self.method {
            FileMethod::Lzfse => {
                read_exactly(LzfseRingDecoder::default().reader_bytes(&self.bytes), &mut out, self.unpacked)?;
            }
            FileMethod::Lzma => {
                let mut rest = self.bytes.as_slice();
                read_exactly(XzReader::new_mem_limit(&mut rest, false, XZ_MEMORY_KIB), &mut out, self.unpacked)?;
                if !rest.is_empty() {
                    return None;
                }
            }
        }
        FileMessage::in_block(&out).ok()
    }
}

// Reads to the stream's end, and one byte past the length at most, so a stream that holds more is told by it.
fn read_exactly(reader: impl Read, out: &mut Vec<u8>, length: usize) -> Option<()> {
    reader.take(length as u64 + 1).read_to_end(out).ok()?;
    (out.len() == length).then_some(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn nothing_is_kept_past_the_packed_length() {
        let mut block = Unpacking::new(FileMethod::Lzfse, 9, 3);
        assert!(block.take(&[1, 2]) && !block.take(&[3, 4]) && !block.is_whole());
        assert!(block.take(&[3]) && block.is_whole() && !block.take(&[4]));
    }
}
