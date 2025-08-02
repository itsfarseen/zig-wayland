const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    destroy = 0,
    grab = 1,
    reposition = 2,
};

pub const Request = union(RequestOpcode) {
    destroy: struct {
    },
    grab: struct {
        seat: u32,
        serial: u32,
    },
    reposition: struct {
        positioner: u32,
        token: u32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.destroy => {},
            RequestOpcode.grab => |value| {
                try buf.u32le(value.seat);
                try buf.u32le(value.serial);
            },
            RequestOpcode.reposition => |value| {
                try buf.u32le(value.positioner);
                try buf.u32le(value.token);
            },
        }
    }
};

pub const EventOpcode = enum(u16) {
    configure = 0,
    popup_done = 1,
    repositioned = 2,
};

pub const Event = union(EventOpcode) {
    configure: struct {
        x: i32,
        y: i32,
        width: i32,
        height: i32,
    },
    popup_done: struct {
    },
    repositioned: struct {
        token: u32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.configure) => {
                return .{
                    .configure = .{
                        .x = try buf.i32le(),
                        .y = try buf.i32le(),
                        .width = try buf.i32le(),
                        .height = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.popup_done) => {
                return .{
                    .popup_done = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.repositioned) => {
                return .{
                    .repositioned = .{
                        .token = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
