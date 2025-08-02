const std = @import("std");

pub fn Buffer(buf_size: comptime_int) type {
    return struct {
        data: [buf_size]u8,
        len: usize = 0,

        pub fn init() Buffer(buf_size) {
            return Buffer{ .data = undefined };
        }

        pub fn clear(self: *Buffer) void {
            self.len = 0;
        }

        pub fn writeBytes(self: *Buffer, bytes: []const u8) void {
            const bytes_len = bytes.len;
            if (self.len + bytes_len > buf_size) {
                return;
            }
            std.mem.copyForwards(u8, self.data[self.len..], bytes);
            self.len += bytes_len;
        }

        pub fn writeU16LE(self: *Buffer, value: u16) void {
            std.mem.writeUint(u16, self.data[self.len .. self.len + 2], value, .little);
            self.len += 2;
        }

        pub fn writeI32LE(self: *Buffer, value: i32) void {
            std.mem.writeInt(i32, self.data[self.len .. self.len + 4], value, .little);
            self.len += 4;
        }

        pub fn writeU32LE(self: *Buffer, value: u32) void {
            std.mem.writeUint(u32, self.data[self.len .. self.len + 4], value, .little);
            self.len += 4;
        }

        pub fn asSlice(self: *Buffer) []const u8 {
            return self.data[0..self.len];
        }
    };
}
