//! Turns the picture of a panel mounted on its side, upside down or mirrored the way a person sees it: the compositor
//! copies a display's rows as its panel has them.

use wayland_client::protocol::wl_output::Transform;

// Read and written in squares this many pixels a side, as a row of one is a column of the other: a 3840 by 2160 picture
// on its side takes 5 ms (median of 200, in a container on an M-series Mac), and 14 ms by whole columns.
const SQUARE: usize = 64;

/// A picture as the compositor stored it: its pixels, their size in bytes, the bytes from a row to the next, its size
/// in pixels, whether its rows are bottom up, and how its panel is turned.
pub struct Stored<'a> {
    pub pixels: &'a [u8],
    pub each: usize,
    pub stride: usize,
    pub size: (u32, u32),
    pub flipped: bool,
    pub transform: Transform,
}

/// A picture's size as a person sees it, from the panel's: a panel on its side has its rows seen as columns.
pub fn seen(size: (u32, u32), transform: Transform) -> (u32, u32) {
    match transform {
        Transform::_90 | Transform::_270 | Transform::Flipped90 | Transform::Flipped270 => (size.1, size.0),
        _ => size,
    }
}

impl Stored<'_> {
    // Where the pixel a person sees at `x` and `y` begins.
    fn at(&self, x: usize, y: usize) -> usize {
        let (width, height) = seen(self.size, self.transform);
        let (right, below) = (width as usize - 1 - x, height as usize - 1 - y);
        let (column, row) = match self.transform {
            Transform::_90 => (y, right),
            Transform::_180 => (right, below),
            Transform::_270 => (below, x),
            Transform::Flipped => (right, y),
            Transform::Flipped90 => (y, x),
            Transform::Flipped180 => (x, below),
            Transform::Flipped270 => (below, right),
            _ => (x, y),
        };
        let row = if self.flipped { self.size.1 as usize - 1 - row } else { row };
        row * self.stride + column * self.each
    }

    /// The part a person sees at this left, top, width and height, at least two pixels each way, in rows with nothing
    /// between them.
    pub fn upright(&self, part: (u32, u32, u32, u32), into: &mut Vec<u8>) {
        match self.each {
            3 => self.turn::<3>(part, into),
            _ => self.turn::<4>(part, into),
        }
    }

    fn turn<const EACH: usize>(&self, part: (u32, u32, u32, u32), into: &mut Vec<u8>) {
        let (left, top, width, height) = (part.0 as usize, part.1 as usize, part.2 as usize, part.3 as usize);
        let first = self.at(left, top) as isize;
        // How far on in what is stored the next pixel seen is, to the right and below.
        let across = self.at(left + 1, top) as isize - first;
        let down = self.at(left, top + 1) as isize - first;
        into.resize(width * height * EACH, 0);
        let (into, _) = into.as_chunks_mut::<EACH>();
        for square_top in (0..height).step_by(SQUARE) {
            for square_left in (0..width).step_by(SQUARE) {
                let right = (square_left + SQUARE).min(width);
                for y in square_top..(square_top + SQUARE).min(height) {
                    let mut from = first + y as isize * down + square_left as isize * across;
                    for pixel in &mut into[y * width + square_left..y * width + right] {
                        pixel.copy_from_slice(&self.pixels[from as usize..from as usize + EACH]);
                        from += across;
                    }
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::Stored;
    use wayland_client::protocol::wl_output::Transform;

    // Three wide and two high as stored, a letter a pixel of four bytes, with another between rows.
    fn seen(transform: Transform, flipped: bool, part: (u32, u32, u32, u32)) -> String {
        let pixels: Vec<u8> = "abc-def-".bytes().flat_map(|letter| [letter; 4]).collect();
        let stored = Stored { pixels: &pixels, each: 4, stride: 16, size: (3, 2), flipped, transform };
        let mut into = Vec::new();
        stored.upright(part, &mut into);
        into.iter().step_by(4).map(|letter| char::from(*letter)).collect()
    }

    #[test]
    fn a_turned_panels_picture_is_seen_upright() {
        assert_eq!(seen(Transform::Normal, false, (0, 0, 3, 2)), "abcdef");
        assert_eq!(seen(Transform::_90, false, (0, 0, 2, 3)), "daebfc");
        assert_eq!(seen(Transform::_180, false, (0, 0, 3, 2)), "fedcba");
        assert_eq!(seen(Transform::_270, false, (0, 0, 2, 3)), "cfbead");
        assert_eq!(seen(Transform::Flipped, false, (0, 0, 3, 2)), "cbafed");
        assert_eq!(seen(Transform::Flipped90, false, (0, 0, 2, 3)), "adbecf");
        assert_eq!(seen(Transform::Flipped180, false, (0, 0, 3, 2)), "defabc");
        assert_eq!(seen(Transform::Flipped270, false, (0, 0, 2, 3)), "fcebda");
    }

    #[test]
    fn a_part_is_taken_where_it_is_seen_and_rows_stored_bottom_up_are_turned_too() {
        assert_eq!(seen(Transform::_180, false, (1, 0, 2, 2)), "edba");
        assert_eq!(seen(Transform::_180, true, (0, 0, 3, 2)), "cbafed");
    }
}
