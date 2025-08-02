const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    destroy = 0,
    attach = 1,
    damage = 2,
    frame = 3,
    set_opaque_region = 4,
    set_input_region = 5,
    commit = 6,
    set_buffer_transform = 7,
    set_buffer_scale = 8,
    damage_buffer = 9,
    offset = 10,
};

pub const Request = union(RequestOpcode) {
    destroy: struct {
    },
    attach: struct {
        buffer: u32,
        x: i32,
        y: i32,
    },
    damage: struct {
        x: i32,
        y: i32,
        width: i32,
        height: i32,
    },
    frame: struct {
        callback: u32,
    },
    set_opaque_region: struct {
        region: u32,
    },
    set_input_region: struct {
        region: u32,
    },
    commit: struct {
    },
    set_buffer_transform: struct {
        transform: i32,
    },
    set_buffer_scale: struct {
        scale: i32,
    },
    damage_buffer: struct {
        x: i32,
        y: i32,
        width: i32,
        height: i32,
    },
    offset: struct {
        x: i32,
        y: i32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.destroy => {},
            RequestOpcode.attach => |value| {
                try buf.u32le(value.buffer);
                try buf.i32le(value.x);
                try buf.i32le(value.y);
            },
            RequestOpcode.damage => |value| {
                try buf.i32le(value.x);
                try buf.i32le(value.y);
                try buf.i32le(value.width);
                try buf.i32le(value.height);
            },
            RequestOpcode.frame => |value| {
                try buf.u32le(value.callback);
            },
            RequestOpcode.set_opaque_region => |value| {
                try buf.u32le(value.region);
            },
            RequestOpcode.set_input_region => |value| {
                try buf.u32le(value.region);
            },
            RequestOpcode.commit => {},
            RequestOpcode.set_buffer_transform => |value| {
                try buf.i32le(value.transform);
            },
            RequestOpcode.set_buffer_scale => |value| {
                try buf.i32le(value.scale);
            },
            RequestOpcode.damage_buffer => |value| {
                try buf.i32le(value.x);
                try buf.i32le(value.y);
                try buf.i32le(value.width);
                try buf.i32le(value.height);
            },
            RequestOpcode.offset => |value| {
                try buf.i32le(value.x);
                try buf.i32le(value.y);
            },
        }
    }
};

pub const EventOpcode = enum(u16) {
    enter = 0,
    leave = 1,
    preferred_buffer_scale = 2,
    preferred_buffer_transform = 3,
};

pub const Event = union(EventOpcode) {
    enter: struct {
        output: u32,
    },
    leave: struct {
        output: u32,
    },
    preferred_buffer_scale: struct {
        factor: i32,
    },
    preferred_buffer_transform: struct {
        transform: u32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.enter) => {
                return .{
                    .enter = .{
                        .output = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.leave) => {
                return .{
                    .leave = .{
                        .output = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.preferred_buffer_scale) => {
                return .{
                    .preferred_buffer_scale = .{
                        .factor = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.preferred_buffer_transform) => {
                return .{
                    .preferred_buffer_transform = .{
                        .transform = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
