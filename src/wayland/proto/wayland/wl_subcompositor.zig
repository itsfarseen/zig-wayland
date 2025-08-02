const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    destroy = 0,
    get_subsurface = 1,
};

pub const Request = union(RequestOpcode) {
    destroy: struct {
    },
    get_subsurface: struct {
        id: u32,
        surface: u32,
        parent: u32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.destroy => {},
            RequestOpcode.get_subsurface => |value| {
                try buf.u32le(value.id);
                try buf.u32le(value.surface);
                try buf.u32le(value.parent);
            },
        }
    }
};

