const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    destroy = 0,
    set_position = 1,
    place_above = 2,
    place_below = 3,
    set_sync = 4,
    set_desync = 5,
};

pub const Request = union(RequestOpcode) {
    destroy: struct {
    },
    set_position: struct {
        x: i32,
        y: i32,
    },
    place_above: struct {
        sibling: u32,
    },
    place_below: struct {
        sibling: u32,
    },
    set_sync: struct {
    },
    set_desync: struct {
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.destroy => {},
            RequestOpcode.set_position => |value| {
                try buf.i32le(value.x);
                try buf.i32le(value.y);
            },
            RequestOpcode.place_above => |value| {
                try buf.u32le(value.sibling);
            },
            RequestOpcode.place_below => |value| {
                try buf.u32le(value.sibling);
            },
            RequestOpcode.set_sync => {},
            RequestOpcode.set_desync => {},
        }
    }
};

