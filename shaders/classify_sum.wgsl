// How many tiles of the pair were found nowhere in the other frame, and how many changed tiles moved unlike every
// neighbour: what moves, moves together, and the tiles of an unrelated picture match all over the place.
struct Par { gw: u32, gh: u32, floor: u32, _b: u32 };
@group(0) @binding(0) var<storage, read_write> stats: array<atomic<u32>, 7>;
@group(0) @binding(1) var<storage, read> tiles: array<u32>;
@group(0) @binding(2) var<uniform> pp: Par;

const TILES_X = 12;
const TILES_Y = 9;

fn shift(t: u32) -> vec2<i32> {
    return vec2<i32>(i32(t & 63u), i32((t >> 6u) & 63u));
}

@compute @workgroup_size(1)
fn main() {
    if (atomicLoad(&stats[0]) < pp.floor) { return; }
    var lost = 0u;
    var astray = 0u;
    for (var layer = 0; layer < 2; layer++) {
        for (var y = 0; y < TILES_Y; y++) {
            for (var x = 0; x < TILES_X; x++) {
                let t = tiles[(layer * TILES_Y + y) * TILES_X + x];
                lost += t >> 31u;
                if ((t & 0x40000000u) == 0u) { continue; }
                var alone = true;
                for (var n = 0; n < 4; n++) {
                    let p = vec2<i32>(x, y) + vec2<i32>(i32(n == 0) - i32(n == 1), i32(n == 2) - i32(n == 3));
                    if (p.x < 0 || p.y < 0 || p.x >= TILES_X || p.y >= TILES_Y) { continue; }
                    let d = abs(shift(tiles[(layer * TILES_Y + p.y) * TILES_X + p.x]) - shift(t));
                    if (d.x <= 2 && d.y <= 2) { alone = false; }
                }
                astray += u32(alone);
            }
        }
    }
    atomicStore(&stats[3], lost);
    atomicStore(&stats[4], astray);
}
