const std = @import("std");
const Allocator = std.mem.Allocator;

const Ids = @import("./ids.zig");
const wl_proto = @import("../proto/_index.zig");

pub const Window = struct {
    allocator: Allocator,
    ids: *Ids,
    wl_compositor: u32,
    wl_shm: u32,
    xdg_wm_base: u32,

    pub fn init(allocator: Allocator, globals: anytype) Window {
        const window = Window{
            .allocator = allocator,
            .wl_compositor = globals.wl_compositor,
            .wl_shm = globals.wl_shm,
            .xdg_wm_base = globals.xdg_wm_base,
        };
        return window;
    }
};
