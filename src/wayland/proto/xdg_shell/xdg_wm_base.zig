const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    destroy = 0,
    create_positioner = 1,
    get_xdg_surface = 2,
    pong = 3,
};

pub const Request = union(RequestOpcode) {
    destroy: struct {
    },
    create_positioner: struct {
        id: u32,
    },
    get_xdg_surface: struct {
        id: u32,
        surface: u32,
    },
    pong: struct {
        serial: u32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.destroy => {},
            RequestOpcode.create_positioner => |value| {
                try buf.u32le(value.id);
            },
            RequestOpcode.get_xdg_surface => |value| {
                try buf.u32le(value.id);
                try buf.u32le(value.surface);
            },
            RequestOpcode.pong => |value| {
                try buf.u32le(value.serial);
            },
        }
    }
};

pub const EventOpcode = enum(u16) {
    ping = 0,
};

pub const Event = union(EventOpcode) {
    ping: struct {
        serial: u32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.ping) => {
                return .{
                    .ping = .{
                        .serial = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
