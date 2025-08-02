const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    sync = 0,
    get_registry = 1,
};

pub const Request = union(RequestOpcode) {
    sync: struct {
        callback: u32,
    },
    get_registry: struct {
        registry: u32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.sync => |value| {
                try buf.u32le(value.callback);
            },
            RequestOpcode.get_registry => |value| {
                try buf.u32le(value.registry);
            },
        }
    }
};

pub const EventOpcode = enum(u16) {
    error_ = 0,
    delete_id = 1,
};

pub const Event = union(EventOpcode) {
    error_: struct {
        object_id: u32,
        code: u32,
        message: []const u8,
    },
    delete_id: struct {
        id: u32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.error_) => {
                return .{
                    .error_ = .{
                        .object_id = try buf.u32le(),
                        .code = try buf.u32le(),
                        .message = try buf.str(),
                    },
                };
            },
            @intFromEnum(EventOpcode.delete_id) => {
                return .{
                    .delete_id = .{
                        .id = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
