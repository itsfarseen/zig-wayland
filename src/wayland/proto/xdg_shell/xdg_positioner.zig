const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    destroy = 0,
    set_size = 1,
    set_anchor_rect = 2,
    set_anchor = 3,
    set_gravity = 4,
    set_constraint_adjustment = 5,
    set_offset = 6,
    set_reactive = 7,
    set_parent_size = 8,
    set_parent_configure = 9,
};

pub const Request = union(RequestOpcode) {
    destroy: struct {
    },
    set_size: struct {
        width: i32,
        height: i32,
    },
    set_anchor_rect: struct {
        x: i32,
        y: i32,
        width: i32,
        height: i32,
    },
    set_anchor: struct {
        anchor: u32,
    },
    set_gravity: struct {
        gravity: u32,
    },
    set_constraint_adjustment: struct {
        constraint_adjustment: u32,
    },
    set_offset: struct {
        x: i32,
        y: i32,
    },
    set_reactive: struct {
    },
    set_parent_size: struct {
        parent_width: i32,
        parent_height: i32,
    },
    set_parent_configure: struct {
        serial: u32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.destroy => {},
            RequestOpcode.set_size => |value| {
                try buf.i32le(value.width);
                try buf.i32le(value.height);
            },
            RequestOpcode.set_anchor_rect => |value| {
                try buf.i32le(value.x);
                try buf.i32le(value.y);
                try buf.i32le(value.width);
                try buf.i32le(value.height);
            },
            RequestOpcode.set_anchor => |value| {
                try buf.u32le(value.anchor);
            },
            RequestOpcode.set_gravity => |value| {
                try buf.u32le(value.gravity);
            },
            RequestOpcode.set_constraint_adjustment => |value| {
                try buf.u32le(value.constraint_adjustment);
            },
            RequestOpcode.set_offset => |value| {
                try buf.i32le(value.x);
                try buf.i32le(value.y);
            },
            RequestOpcode.set_reactive => {},
            RequestOpcode.set_parent_size => |value| {
                try buf.i32le(value.parent_width);
                try buf.i32le(value.parent_height);
            },
            RequestOpcode.set_parent_configure => |value| {
                try buf.u32le(value.serial);
            },
        }
    }
};

