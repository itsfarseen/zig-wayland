const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    release = 0,
};

pub const Request = union(RequestOpcode) {
    release: struct {
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        _ = buf; // suppress unused error
        switch (self.*) {  
            RequestOpcode.release => {},
        }
    }
};

pub const EventOpcode = enum(u16) {
    keymap = 0,
    enter = 1,
    leave = 2,
    key = 3,
    modifiers = 4,
    repeat_info = 5,
};

pub const Event = union(EventOpcode) {
    keymap: struct {
        format: u32,
        fd: fd_t,
        size: u32,
    },
    enter: struct {
        serial: u32,
        surface: u32,
        keys: []const u8,
    },
    leave: struct {
        serial: u32,
        surface: u32,
    },
    key: struct {
        serial: u32,
        time: u32,
        key: u32,
        state: u32,
    },
    modifiers: struct {
        serial: u32,
        mods_depressed: u32,
        mods_latched: u32,
        mods_locked: u32,
        group: u32,
    },
    repeat_info: struct {
        rate: i32,
        delay: i32,
    },

    pub fn getFds(self: *const Event, out: []fd_t) usize {
        switch (self.*) {
            EventOpcode.keymap => |value| {
                out[0] = value.fd;
                return 1;
            },
            else => return 0,
        }
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.keymap) => {
                return .{
                    .keymap = .{
                        .format = try buf.u32le(),
                        .size = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.enter) => {
                return .{
                    .enter = .{
                        .serial = try buf.u32le(),
                        .surface = try buf.u32le(),
                        .keys = try buf.bytes(),
                    },
                };
            },
            @intFromEnum(EventOpcode.leave) => {
                return .{
                    .leave = .{
                        .serial = try buf.u32le(),
                        .surface = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.key) => {
                return .{
                    .key = .{
                        .serial = try buf.u32le(),
                        .time = try buf.u32le(),
                        .key = try buf.u32le(),
                        .state = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.modifiers) => {
                return .{
                    .modifiers = .{
                        .serial = try buf.u32le(),
                        .mods_depressed = try buf.u32le(),
                        .mods_latched = try buf.u32le(),
                        .mods_locked = try buf.u32le(),
                        .group = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.repeat_info) => {
                return .{
                    .repeat_info = .{
                        .rate = try buf.i32le(),
                        .delay = try buf.i32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
