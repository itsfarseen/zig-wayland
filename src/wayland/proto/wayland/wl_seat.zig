const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    get_pointer = 0,
    get_keyboard = 1,
    get_touch = 2,
    release = 3,
};

pub const Request = union(RequestOpcode) {
    get_pointer: struct {
        id: u32,
    },
    get_keyboard: struct {
        id: u32,
    },
    get_touch: struct {
        id: u32,
    },
    release: struct {
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.get_pointer => |value| {
                try buf.u32le(value.id);
            },
            RequestOpcode.get_keyboard => |value| {
                try buf.u32le(value.id);
            },
            RequestOpcode.get_touch => |value| {
                try buf.u32le(value.id);
            },
            RequestOpcode.release => {},
        }
    }
};

pub const EventOpcode = enum(u16) {
    capabilities = 0,
    name = 1,
};

pub const Event = union(EventOpcode) {
    capabilities: struct {
        capabilities: u32,
    },
    name: struct {
        name: []const u8,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.capabilities) => {
                return .{
                    .capabilities = .{
                        .capabilities = try buf.u32le(),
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
            else => return error.InvalidEvent,
        }
    }
};
