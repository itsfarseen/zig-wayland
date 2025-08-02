const std = @import("std");

pub const Writer = struct {
    data: []u8,
    len: usize = 0,

    pub fn init(data: []u8) Writer {
        return Writer{ .data = data };
    }

    pub fn clear(self: *Writer) void {
        self.len = 0;
    }

    pub fn bytesRaw(self: *Writer, value: []const u8) !void {
        const bytes_len = value.len;
        if (self.len + bytes_len > self.data.len) {
            return error.BufferOverflow;
        }
        std.mem.copyForwards(u8, self.data[self.len .. self.len + bytes_len], value);
        self.len += bytes_len;
    }

    pub fn bytes(self: *Writer, value: []const u8) !void {
        try self.u32le(@intCast(value.len));
        try self.bytesRaw(value);

        // pad to 4 bytes
        const padding = paddingLen(value.len);
        const padding_bytes = [_]u8{ 0, 0, 0, 0 };
        try self.bytesRaw(padding_bytes[0..padding]);
    }

    pub fn str(self: *Writer, value: []const u8) !void {
        const len: u32 = @intCast(value.len + 1); // length of string + NULL terminator
        try self.u32le(len);
        try self.bytesRaw(value);
        try self.bytesRaw(&.{0}); // NULL terminator

        // pad to 4 bytes
        const padding = paddingLen(value.len + 1);
        const padding_bytes = [_]u8{ 0, 0, 0, 0 };
        try self.bytesRaw(padding_bytes[0..padding]);
    }

    pub fn u16le(self: *Writer, value: u16) !void {
        try self.writeInt(u16, value);
    }

    pub fn i32le(self: *Writer, value: i32) !void {
        try self.writeInt(i32, value);
    }

    pub fn u32le(self: *Writer, value: u32) !void {
        try self.writeInt(u32, value);
    }

    pub fn u64le(self: *Writer, value: u64) !void {
        try self.writeInt(u64, value);
    }

    pub fn asSlice(self: *Writer) []const u8 {
        return self.data[0..self.len];
    }

    fn writeInt(self: *Writer, comptime T: type, value: T) !void {
        const len = @sizeOf(T);
        if (self.len + len > self.data.len) {
            return error.BufferOverflow;
        }
        var b: [len]u8 = undefined;
        std.mem.writeInt(T, &b, value, .little);
        std.mem.copyForwards(u8, self.data[self.len .. self.len + len], &b);
        self.len += len;
    }
};

pub const Reader = struct {
    pub const Error = error{
        EOF,
    };

    data: []const u8,
    pos: usize = 0,

    pub fn init(data: []const u8) Reader {
        return Reader{ .data = data };
    }

    pub fn isEOF(self: *Reader) bool {
        return self.pos >= self.data.len;
    }

    pub fn bytesRaw(self: *Reader, len: usize) Error![]const u8 {
        if (self.pos + len > self.data.len) {
            return error.EOF;
        }

        const value = self.data[self.pos .. self.pos + len];
        self.pos += len;

        return value;
    }

    pub fn bytes(self: *Reader) Error![]const u8 {
        const len = try self.u32le();
        if (self.pos + len > self.data.len) {
            return error.EOF;
        }

        const value = try self.bytesRaw(len);

        // skip padding
        const padding = paddingLen(len);
        self.pos += padding;

        return value;
    }

    pub fn str(self: *Reader) Error![]const u8 {
        const len = try self.u32le();
        if (self.pos + len > self.data.len) {
            return error.EOF;
        }

        const value = try self.bytesRaw(len);

        // skip padding
        const padding = paddingLen(len);
        self.pos += padding;

        const value_without_null = value[0 .. len - 1]; // exclude NULL terminator
        return value_without_null;
    }

    pub fn u16le(self: *Reader) Error!u16 {
        if (self.pos + 2 > self.data.len) {
            return error.EOF;
        }
        const value = std.mem.readVarInt(u16, self.data[self.pos .. self.pos + 2], .little);
        self.pos += 2;
        return value;
    }

    pub fn i32le(self: *Reader) Error!i32 {
        if (self.pos + 4 > self.data.len) {
            return error.EOF;
        }
        const value = std.mem.readVarInt(i32, self.data[self.pos .. self.pos + 4], .little);
        self.pos += 4;
        return value;
    }

    pub fn u32le(self: *Reader) Error!u32 {
        if (self.pos + 4 > self.data.len) {
            return error.EOF;
        }
        const value = std.mem.readVarInt(u32, self.data[self.pos .. self.pos + 4], .little);
        self.pos += 4;
        return value;
    }

    pub fn u64le(self: *Reader) Error!u64 {
        if (self.pos + 8 > self.data.len) {
            return error.EOF;
        }
        const value = std.mem.readVarInt(u64, self.data[self.pos .. self.pos + 8], .little);
        self.pos += 8;
        return value;
    }
};

inline fn paddingLen(len: usize) usize {
    const padding: usize = ((len + 3) & ~@as(usize, 0b11)) - len;
    return padding;
}
