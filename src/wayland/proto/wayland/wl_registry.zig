const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    bind = 0,
};

pub const Request = union(RequestOpcode) {
    bind: struct {
        name: u32,
        id_interface: []const u8,
        id_version: u32,
        id: u32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.bind => |value| {
                try buf.u32le(value.name);
                try buf.str(value.id_interface);
                try buf.u32le(value.id_version);
                try buf.u32le(value.id);
            },
        }
    }
};

pub const EventOpcode = enum(u16) {
    global = 0,
    global_remove = 1,
};

pub const Event = union(EventOpcode) {
    global: struct {
        name: u32,
        interface: []const u8,
        version: u32,
    },
    global_remove: struct {
        name: u32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.global) => {
                return .{
                    .global = .{
                        .name = try buf.u32le(),
                        .interface = try buf.str(),
                        .version = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.global_remove) => {
                return .{
                    .global_remove = .{
                        .name = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
