const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    accept = 0,
    receive = 1,
    destroy = 2,
    finish = 3,
    set_actions = 4,
};

pub const Request = union(RequestOpcode) {
    accept: struct {
        serial: u32,
        mime_type: []const u8,
    },
    receive: struct {
        mime_type: []const u8,
        fd: fd_t,
    },
    destroy: struct {
    },
    finish: struct {
    },
    set_actions: struct {
        dnd_actions: u32,
        preferred_action: u32,
    },

    pub fn getFds(self: *const Request, out: []fd_t) usize {
        switch (self.*) {
            RequestOpcode.receive => |value| {
                out[0] = value.fd;
                return 1;
            },
            else => return 0,
        }
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.accept => |value| {
                try buf.u32le(value.serial);
                try buf.str(value.mime_type);
            },
            RequestOpcode.receive => |value| {
                try buf.str(value.mime_type);
            },
            RequestOpcode.destroy => {},
            RequestOpcode.finish => {},
            RequestOpcode.set_actions => |value| {
                try buf.u32le(value.dnd_actions);
                try buf.u32le(value.preferred_action);
            },
        }
    }
};

pub const EventOpcode = enum(u16) {
    offer = 0,
    source_actions = 1,
    action = 2,
};

pub const Event = union(EventOpcode) {
    offer: struct {
        mime_type: []const u8,
    },
    source_actions: struct {
        source_actions: u32,
    },
    action: struct {
        dnd_action: u32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.offer) => {
                return .{
                    .offer = .{
                        .mime_type = try buf.str(),
                    },
                };
            },
            @intFromEnum(EventOpcode.source_actions) => {
                return .{
                    .source_actions = .{
                        .source_actions = try buf.u32le(),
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
