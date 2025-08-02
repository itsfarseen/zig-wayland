const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    create_pool = 0,
    release = 1,
};

pub const Request = union(RequestOpcode) {
    create_pool: struct {
        id: u32,
        fd: fd_t,
        size: i32,
    },
    release: struct {
    },

    pub fn getFds(self: *const Request, out: []fd_t) usize {
        switch (self.*) {
            RequestOpcode.create_pool => |value| {
                out[0] = value.fd;
                return 1;
            },
            else => return 0,
        }
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.create_pool => |value| {
                try buf.u32le(value.id);
                try buf.i32le(value.size);
            },
            RequestOpcode.release => {},
        }
    }
};

pub const EventOpcode = enum(u16) {
    format = 0,
};

pub const Event = union(EventOpcode) {
    format: struct {
        format: u32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.format) => {
                return .{
                    .format = .{
                        .format = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
