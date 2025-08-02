const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    destroy = 0,
    add = 1,
    subtract = 2,
};

pub const Request = union(RequestOpcode) {
    destroy: struct {
    },
    add: struct {
        x: i32,
        y: i32,
        width: i32,
        height: i32,
    },
    subtract: struct {
        x: i32,
        y: i32,
        width: i32,
        height: i32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.destroy => {},
            RequestOpcode.add => |value| {
                try buf.i32le(value.x);
                try buf.i32le(value.y);
                try buf.i32le(value.width);
                try buf.i32le(value.height);
            },
            RequestOpcode.subtract => |value| {
                try buf.i32le(value.x);
                try buf.i32le(value.y);
                try buf.i32le(value.width);
                try buf.i32le(value.height);
            },
        }
    }
};

