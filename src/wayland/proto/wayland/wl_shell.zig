const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    get_shell_surface = 0,
};

pub const Request = union(RequestOpcode) {
    get_shell_surface: struct {
        id: u32,
        surface: u32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.get_shell_surface => |value| {
                try buf.u32le(value.id);
                try buf.u32le(value.surface);
            },
        }
    }
};

