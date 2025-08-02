const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    create_buffer = 0,
    destroy = 1,
    resize = 2,
};

pub const Request = union(RequestOpcode) {
    create_buffer: struct {
        id: u32,
        offset: i32,
        width: i32,
        height: i32,
        stride: i32,
        format: u32,
    },
    destroy: struct {
    },
    resize: struct {
        size: i32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.create_buffer => |value| {
                try buf.u32le(value.id);
                try buf.i32le(value.offset);
                try buf.i32le(value.width);
                try buf.i32le(value.height);
                try buf.i32le(value.stride);
                try buf.u32le(value.format);
            },
            RequestOpcode.destroy => {},
            RequestOpcode.resize => |value| {
                try buf.i32le(value.size);
            },
        }
    }
};

