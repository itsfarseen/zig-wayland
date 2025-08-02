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
    geometry = 0,
    mode = 1,
    done = 2,
    scale = 3,
    name = 4,
    description = 5,
};

pub const Event = union(EventOpcode) {
    geometry: struct {
        x: i32,
        y: i32,
        physical_width: i32,
        physical_height: i32,
        subpixel: i32,
        make: []const u8,
        model: []const u8,
        transform: i32,
    },
    mode: struct {
        flags: u32,
        width: i32,
        height: i32,
        refresh: i32,
    },
    done: struct {
    },
    scale: struct {
        factor: i32,
    },
    name: struct {
        name: []const u8,
    },
    description: struct {
        description: []const u8,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.geometry) => {
                return .{
                    .geometry = .{
                        .x = try buf.i32le(),
                        .y = try buf.i32le(),
                        .physical_width = try buf.i32le(),
                        .physical_height = try buf.i32le(),
                        .subpixel = try buf.i32le(),
                        .make = try buf.str(),
                        .model = try buf.str(),
                        .transform = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.mode) => {
                return .{
                    .mode = .{
                        .flags = try buf.u32le(),
                        .width = try buf.i32le(),
                        .height = try buf.i32le(),
                        .refresh = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.done) => {
                return .{
                    .done = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.scale) => {
                return .{
                    .scale = .{
                        .factor = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.name) => {
                return .{
                    .name = .{
                        .name = try buf.str(),
                    },
                };
            },
            @intFromEnum(EventOpcode.description) => {
                return .{
                    .description = .{
                        .description = try buf.str(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
