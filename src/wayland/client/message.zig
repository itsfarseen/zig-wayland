const std = @import("std");
const Reader = @import("../serialization.zig").Reader;

pub const Message = struct {
    object_id: u32,
    opcode: u16,
    args: []const u8,

    pub fn parse(reader: *Reader) Reader.Error!Message {
        const object_id = try reader.u32le();
        const opcode = try reader.u16le();
        const len = try reader.u16le();
        const args = try reader.bytesRaw(len - 8);
        return Message{ .object_id = object_id, .opcode = opcode, .args = args };
    }
};
