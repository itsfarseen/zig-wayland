const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    release = 0,
};

pub const Request = union(RequestOpcode) {
    release: struct {
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        _ = buf; // suppress unused error
        switch (self.*) {  
            RequestOpcode.release => {},
        }
    }
};

pub const EventOpcode = enum(u16) {
    down = 0,
    up = 1,
    motion = 2,
    frame = 3,
    cancel = 4,
    shape = 5,
    orientation = 6,
};

pub const Event = union(EventOpcode) {
    down: struct {
        serial: u32,
        time: u32,
        surface: u32,
        id: i32,
        x: i32,
        y: i32,
    },
    up: struct {
        serial: u32,
        time: u32,
        id: i32,
    },
    motion: struct {
        time: u32,
        id: i32,
        x: i32,
        y: i32,
    },
    frame: struct {
    },
    cancel: struct {
    },
    shape: struct {
        id: i32,
        major: i32,
        minor: i32,
    },
    orientation: struct {
        id: i32,
        orientation: i32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.down) => {
                return .{
                    .down = .{
                        .serial = try buf.u32le(),
                        .time = try buf.u32le(),
                        .surface = try buf.u32le(),
                        .id = try buf.i32le(),
                        .x = try buf.i32le(),
                        .y = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.up) => {
                return .{
                    .up = .{
                        .serial = try buf.u32le(),
                        .time = try buf.u32le(),
                        .id = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.motion) => {
                return .{
                    .motion = .{
                        .time = try buf.u32le(),
                        .id = try buf.i32le(),
                        .x = try buf.i32le(),
                        .y = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.frame) => {
                return .{
                    .frame = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.cancel) => {
                return .{
                    .cancel = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.shape) => {
                return .{
                    .shape = .{
                        .id = try buf.i32le(),
                        .major = try buf.i32le(),
                        .minor = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.orientation) => {
                return .{
                    .orientation = .{
                        .id = try buf.i32le(),
                        .orientation = try buf.i32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
