const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    create_data_source = 0,
    get_data_device = 1,
};

pub const Request = union(RequestOpcode) {
    create_data_source: struct {
        id: u32,
    },
    get_data_device: struct {
        id: u32,
        seat: u32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.create_data_source => |value| {
                try buf.u32le(value.id);
            },
            RequestOpcode.get_data_device => |value| {
                try buf.u32le(value.id);
                try buf.u32le(value.seat);
            },
        }
    }
};

