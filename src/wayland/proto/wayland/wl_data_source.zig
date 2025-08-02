const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    offer = 0,
    destroy = 1,
    set_actions = 2,
};

pub const Request = union(RequestOpcode) {
    offer: struct {
        mime_type: []const u8,
    },
    destroy: struct {
    },
    set_actions: struct {
        dnd_actions: u32,
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.offer => |value| {
                try buf.str(value.mime_type);
            },
            RequestOpcode.destroy => {},
            RequestOpcode.set_actions => |value| {
                try buf.u32le(value.dnd_actions);
            },
        }
    }
};

pub const EventOpcode = enum(u16) {
    target = 0,
    send = 1,
    cancelled = 2,
    dnd_drop_performed = 3,
    dnd_finished = 4,
    action = 5,
};

pub const Event = union(EventOpcode) {
    target: struct {
        mime_type: []const u8,
    },
    send: struct {
        mime_type: []const u8,
        fd: fd_t,
    },
    cancelled: struct {
    },
    dnd_drop_performed: struct {
    },
    dnd_finished: struct {
    },
    action: struct {
        dnd_action: u32,
    },

    pub fn getFds(self: *const Event, out: []fd_t) usize {
        switch (self.*) {
            EventOpcode.send => |value| {
                out[0] = value.fd;
                return 1;
            },
            else => return 0,
        }
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.target) => {
                return .{
                    .target = .{
                        .mime_type = try buf.str(),
                    },
                };
            },
            @intFromEnum(EventOpcode.send) => {
                return .{
                    .send = .{
                        .mime_type = try buf.str(),
                    },
                };
            },
            @intFromEnum(EventOpcode.cancelled) => {
                return .{
                    .cancelled = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.dnd_drop_performed) => {
                return .{
                    .dnd_drop_performed = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.dnd_finished) => {
                return .{
                    .dnd_finished = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.action) => {
                return .{
                    .action = .{
                        .dnd_action = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
