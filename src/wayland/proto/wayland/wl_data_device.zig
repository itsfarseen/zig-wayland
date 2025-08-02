const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    start_drag = 0,
    set_selection = 1,
    release = 2,
};

pub const Request = union(RequestOpcode) {
    start_drag: struct {
        source: u32,
        origin: u32,
        icon: u32,
        serial: u32,
    },
    set_selection: struct {
        source: u32,
        serial: u32,
    },
    release: struct {
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        switch (self.*) {  
            RequestOpcode.start_drag => |value| {
                try buf.u32le(value.source);
                try buf.u32le(value.origin);
                try buf.u32le(value.icon);
                try buf.u32le(value.serial);
            },
            RequestOpcode.set_selection => |value| {
                try buf.u32le(value.source);
                try buf.u32le(value.serial);
            },
            RequestOpcode.release => {},
        }
    }
};

pub const EventOpcode = enum(u16) {
    data_offer = 0,
    enter = 1,
    leave = 2,
    motion = 3,
    drop = 4,
    selection = 5,
};

pub const Event = union(EventOpcode) {
    data_offer: struct {
        id: u32,
    },
    enter: struct {
        serial: u32,
        surface: u32,
        x: i32,
        y: i32,
        id: u32,
    },
    leave: struct {
    },
    motion: struct {
        time: u32,
        x: i32,
        y: i32,
    },
    drop: struct {
    },
    selection: struct {
        id: u32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.data_offer) => {
                return .{
                    .data_offer = .{
                        .id = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.enter) => {
                return .{
                    .enter = .{
                        .serial = try buf.u32le(),
                        .surface = try buf.u32le(),
                        .x = try buf.i32le(),
                        .y = try buf.i32le(),
                        .id = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.leave) => {
                return .{
                    .leave = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.motion) => {
                return .{
                    .motion = .{
                        .time = try buf.u32le(),
                        .x = try buf.i32le(),
                        .y = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.drop) => {
                return .{
                    .drop = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.selection) => {
                return .{
                    .selection = .{
                        .id = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
