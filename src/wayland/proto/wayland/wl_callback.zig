const fd_t = @import("std").posix.fd_t;
const libSerde = @import("../../serialization.zig");
const Reader = libSerde.Reader;
const Writer = libSerde.Writer;

pub const EventOpcode = enum(u16) {
    done = 0,
};

pub const Event = union(EventOpcode) {
    done: struct {
        callback_data: u32,
    },
    pub fn getFds(self: *const Event, out: []fd_t) usize {
        _ = self;
        _ = out;
        return 0;
    }

    pub fn parse(opcode: u16, args: []const u8) !@This() {
        var buf = Reader.init(args);
        switch (opcode) {  
            @intFromEnum(EventOpcode.done) => {
                return .{
                    .done = .{
                        .callback_data = try buf.u32le(),
                    },
                };
            },
            else => return error.InvalidEvent,
        }
    }
};
