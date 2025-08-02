const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    destroy = 0,
    set_parent = 1,
    set_title = 2,
    set_app_id = 3,
    show_window_menu = 4,
    move = 5,
    resize = 6,
    set_max_size = 7,
    set_min_size = 8,
    set_maximized = 9,
    unset_maximized = 10,
    set_fullscreen = 11,
    unset_fullscreen = 12,
    set_minimized = 13,
};

pub const Request = union(RequestOpcode) {
    destroy: struct {
    },
    set_parent: struct {
        parent: u32,
    },
    set_title: struct {
        title: []const u8,
    },
    set_app_id: struct {
        app_id: []const u8,
    },
    show_window_menu: struct {
        seat: u32,
        serial: u32,
        x: i32,
        y: i32,
    },
    move: struct {
        seat: u32,
        serial: u32,
    },
    resize: struct {
        seat: u32,
        serial: u32,
        edges: u32,
    },
    set_max_size: struct {
        width: i32,
        height: i32,
    },
    set_min_size: struct {
        width: i32,
        height: i32,
    },
    set_maximized: struct {
    },
    unset_maximized: struct {
    },
    set_fullscreen: struct {
        output: u32,
    },
    unset_fullscreen: struct {
    },
    set_minimized: struct {
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.destroy => {},
            RequestOpcode.set_parent => |value| {
                try buf.u32le(value.parent);
            },
            RequestOpcode.set_title => |value| {
                try buf.str(value.title);
            },
            RequestOpcode.set_app_id => |value| {
                try buf.str(value.app_id);
            },
            RequestOpcode.show_window_menu => |value| {
                try buf.u32le(value.seat);
                try buf.u32le(value.serial);
                try buf.i32le(value.x);
                try buf.i32le(value.y);
            },
            RequestOpcode.move => |value| {
                try buf.u32le(value.seat);
                try buf.u32le(value.serial);
            },
            RequestOpcode.resize => |value| {
                try buf.u32le(value.seat);
                try buf.u32le(value.serial);
                try buf.u32le(value.edges);
            },
            RequestOpcode.set_max_size => |value| {
                try buf.i32le(value.width);
                try buf.i32le(value.height);
            },
            RequestOpcode.set_min_size => |value| {
                try buf.i32le(value.width);
                try buf.i32le(value.height);
            },
            RequestOpcode.set_maximized => {},
            RequestOpcode.unset_maximized => {},
            RequestOpcode.set_fullscreen => |value| {
                try buf.u32le(value.output);
            },
            RequestOpcode.unset_fullscreen => {},
            RequestOpcode.set_minimized => {},
        }
    }
};

pub const EventOpcode = enum(u16) {
    configure = 0,
    close = 1,
    configure_bounds = 2,
    wm_capabilities = 3,
};

pub const Event = union(EventOpcode) {
    configure: struct {
        width: i32,
        height: i32,
        states: []const u8,
    },
    close: struct {
    },
    configure_bounds: struct {
        width: i32,
        height: i32,
    },
    wm_capabilities: struct {
        capabilities: []const u8,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.configure) => {
                return .{
                    .configure = .{
                        .width = try buf.i32le(),
                        .height = try buf.i32le(),
                        .states = try buf.bytes(),
                    },
                };
            },
            @intFromEnum(EventOpcode.close) => {
                return .{
                    .close = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.configure_bounds) => {
                return .{
                    .configure_bounds = .{
                        .width = try buf.i32le(),
                        .height = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.wm_capabilities) => {
                return .{
                    .wm_capabilities = .{
                        .capabilities = try buf.bytes(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
