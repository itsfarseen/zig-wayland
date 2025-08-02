const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    destroy = 0,
    get_toplevel = 1,
    get_popup = 2,
    set_window_geometry = 3,
    ack_configure = 4,
};

pub const Request = union(RequestOpcode) {
    destroy: struct {
    },
    get_toplevel: struct {
        id: u32,
    },
    get_popup: struct {
        id: u32,
        parent: u32,
        positioner: u32,
    },
    set_window_geometry: struct {
        x: i32,
        y: i32,
        width: i32,
        height: i32,
    },
    ack_configure: struct {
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
            RequestOpcode.get_toplevel => |value| {
                try buf.u32le(value.id);
            },
            RequestOpcode.get_popup => |value| {
                try buf.u32le(value.id);
                try buf.u32le(value.parent);
                try buf.u32le(value.positioner);
            },
            RequestOpcode.set_window_geometry => |value| {
                try buf.i32le(value.x);
                try buf.i32le(value.y);
                try buf.i32le(value.width);
                try buf.i32le(value.height);
            },
            RequestOpcode.ack_configure => |value| {
                try buf.u32le(value.serial);
            },
        }
    }
};

pub const EventOpcode = enum(u16) {
    configure = 0,
};

pub const Event = union(EventOpcode) {
    configure: struct {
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
            @intFromEnum(EventOpcode.configure) => {
                return .{
                    .configure = .{
                        .serial = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
