const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    create_surface = 0,
    create_region = 1,
};

pub const Request = union(RequestOpcode) {
    create_surface: struct {
        id: u32,
    },
    create_region: struct {
        id: u32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.create_surface => |value| {
                try buf.u32le(value.id);
            },
            RequestOpcode.create_region => |value| {
                try buf.u32le(value.id);
            },
        }
    }
};

