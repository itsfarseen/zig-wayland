const std = @import("std");
const WaylandClient = @import("wayland/client/client.zig").Client;

pub fn main() !void {
    const allocator = std.heap.page_allocator;
    var send_buffer: [4096]u8 = undefined;
    var recv_buffer: [4096]u8 = undefined;
    var client = try WaylandClient.init(allocator, "/run/user/1000/wayland-0", send_buffer[0..], recv_buffer[0..]);
    try client.run();
}
