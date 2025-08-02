const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const RequestOpcode = enum(u16) {
    destroy = 0,
};

pub const Request = union(RequestOpcode) {
    destroy: struct {
    },
    pub fn getFds(self: *const Request, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn serialize(self: *const Request, buf: *Writer) !void {
        _ = buf; // suppress unused error
        switch (self.*) {  
            RequestOpcode.destroy => {},
        }
    }
};

pub const EventOpcode = enum(u16) {
    release = 0,
};

pub const Event = union(EventOpcode) {
    release: struct {
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        _ = args; // suppress unused error
        switch (opcode) {  
            @intFromEnum(EventOpcode.release) => {
                return .{
                    .release = .{
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
