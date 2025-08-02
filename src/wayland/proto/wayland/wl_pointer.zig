const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    set_cursor = 0,
    release = 1,
};

pub const Request = union(RequestOpcode) {
    set_cursor: struct {
        serial: u32,
        surface: u32,
        hotspot_x: i32,
        hotspot_y: i32,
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
            RequestOpcode.set_cursor => |value| {
                try buf.u32le(value.serial);
                try buf.u32le(value.surface);
                try buf.i32le(value.hotspot_x);
                try buf.i32le(value.hotspot_y);
            },
            RequestOpcode.release => {},
        }
    }
};

pub const EventOpcode = enum(u16) {
    enter = 0,
    leave = 1,
    motion = 2,
    button = 3,
    axis = 4,
    frame = 5,
    axis_source = 6,
    axis_stop = 7,
    axis_discrete = 8,
    axis_value120 = 9,
    axis_relative_direction = 10,
};

pub const Event = union(EventOpcode) {
    enter: struct {
        serial: u32,
        surface: u32,
        surface_x: i32,
        surface_y: i32,
    },
    leave: struct {
        serial: u32,
        surface: u32,
    },
    motion: struct {
        time: u32,
        surface_x: i32,
        surface_y: i32,
    },
    button: struct {
        serial: u32,
        time: u32,
        button: u32,
        state: u32,
    },
    axis: struct {
        time: u32,
        axis: u32,
        value: i32,
    },
    frame: struct {
    },
    axis_source: struct {
        axis_source: u32,
    },
    axis_stop: struct {
        time: u32,
        axis: u32,
    },
    axis_discrete: struct {
        axis: u32,
        discrete: i32,
    },
    axis_value120: struct {
        axis: u32,
        value120: i32,
    },
    axis_relative_direction: struct {
        axis: u32,
        direction: u32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.enter) => {
                return .{
                    .enter = .{
                        .serial = try buf.u32le(),
                        .surface = try buf.u32le(),
                        .surface_x = try buf.i32le(),
                        .surface_y = try buf.i32le(),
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
            @intFromEnum(EventOpcode.motion) => {
                return .{
                    .motion = .{
                        .time = try buf.u32le(),
                        .surface_x = try buf.i32le(),
                        .surface_y = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.button) => {
                return .{
                    .button = .{
                        .serial = try buf.u32le(),
                        .time = try buf.u32le(),
                        .button = try buf.u32le(),
                        .state = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.axis) => {
                return .{
                    .axis = .{
                        .time = try buf.u32le(),
                        .axis = try buf.u32le(),
                        .value = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.frame) => {
                return .{
                    .frame = .{
                    },
                };
            },
            @intFromEnum(EventOpcode.axis_source) => {
                return .{
                    .axis_source = .{
                        .axis_source = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.axis_stop) => {
                return .{
                    .axis_stop = .{
                        .time = try buf.u32le(),
                        .axis = try buf.u32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.axis_discrete) => {
                return .{
                    .axis_discrete = .{
                        .axis = try buf.u32le(),
                        .discrete = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.axis_value120) => {
                return .{
                    .axis_value120 = .{
                        .axis = try buf.u32le(),
                        .value120 = try buf.i32le(),
                    },
                };
            },
            @intFromEnum(EventOpcode.axis_relative_direction) => {
                return .{
                    .axis_relative_direction = .{
                        .axis = try buf.u32le(),
                        .direction = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
