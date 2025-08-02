const std = @import("std");
const posix = std.posix;
const mem = std.mem;
const net = std.net;

const Buffer = @import("lib.zig").Buffer;

const libMsg = @import("wayland-protocols/message.zig");

pub const Registry = struct {};
