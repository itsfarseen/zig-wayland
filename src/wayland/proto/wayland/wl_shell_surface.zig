const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    pong = 0,
    move = 1,
    resize = 2,
    set_toplevel = 3,
    set_transient = 4,
    set_fullscreen = 5,
    set_popup = 6,
    set_maximized = 7,
    set_title = 8,
    set_class = 9,
};

pub const Request = union(RequestOpcode) {
    pong: struct {
        serial: u32,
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
    set_toplevel: struct {
    },
    set_transient: struct {
        parent: u32,
        x: i32,
        y: i32,
        flags: u32,
    },
    set_fullscreen: struct {
        method: u32,
        framerate: u32,
        output: u32,
    },
    set_popup: struct {
        seat: u32,
        serial: u32,
        parent: u32,
        x: i32,
        y: i32,
        flags: u32,
    },
    set_maximized: struct {
        output: u32,
    },
    set_title: struct {
        title: []const u8,
    },
    set_class: struct {
        class_: []const u8,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.pong => |value| {
                try buf.u32le(value.serial);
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
            RequestOpcode.set_toplevel => {},
            RequestOpcode.set_transient => |value| {
                try buf.u32le(value.parent);
                try buf.i32le(value.x);
                try buf.i32le(value.y);
                try buf.u32le(value.flags);
            },
            RequestOpcode.set_fullscreen => |value| {
                try buf.u32le(value.method);
                try buf.u32le(value.framerate);
                try buf.u32le(value.output);
            },
            RequestOpcode.set_popup => |value| {
                try buf.u32le(value.seat);
                try buf.u32le(value.serial);
                try buf.u32le(value.parent);
                try buf.i32le(value.x);
                try buf.i32le(value.y);
                try buf.u32le(value.flags);
            },
            RequestOpcode.set_maximized => |value| {
                try buf.u32le(value.output);
            },
            RequestOpcode.set_title => |value| {
                try buf.str(value.title);
            },
            RequestOpcode.set_class => |value| {
                try buf.str(value.class_);
            },
        }
    }
};

pub const EventOpcode = enum(u16) {
    ping = 0,
    configure = 1,
    popup_done = 2,
};

pub const Event = union(EventOpcode) {
    ping: struct {
        serial: u32,
    },
    configure: struct {
        edges: u32,
        width: i32,
        height: i32,
    },
    popup_done: struct {
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.ping) => {
                return .{
                    .ping = .{
                        .serial = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.configure) => {
                return .{
                    .configure = .{
                        .edges = try buf.u32le(),
                        .width = try buf.i32le(),
                        .height = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.popup_done) => {
                return .{
                    .popup_done = .{
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
