const std = @import("std");
const posix = std.posix;
const net = std.net;

const serialization = @import("../serialization.zig");
const Writer = serialization.Writer;

pub const ClientRaw = struct {
    socket: posix.fd_t,

    pub fn init(socket_path: []const u8) !@This() {
        const socket = try posix.socket(posix.AF.UNIX, posix.SOCK.STREAM, 0);
        errdefer posix.close(socket);

        var addr = try net.Address.initUnix(socket_path);
        try posix.connect(socket, &addr.any, addr.getOsSockLen());

        return .{ .socket = socket };
    }

    pub fn deinit(self: *@This()) void {
        posix.close(self.socket);
    }

    pub fn sendBytesWithFds(self: *@This(), bytes: []const u8, fds: []const posix.fd_t) !void {
        const iov: [1]posix.iovec_const = .{
            .{
                .base = bytes.ptr,
                .len = bytes.len,
            },
        };

        var cmsghdr_buf: [4096]u8 = undefined;
        const cmsg = try writeCmsg(&cmsghdr_buf, fds);
        std.debug.print("cmsg: {d} {d}\n", .{ cmsg.len, @intFromPtr(cmsg.ptr) });

        const msg = posix.msghdr_const{
            .name = null,
            .namelen = 0,
            .iov = &iov,
            .iovlen = iov.len,
            .control = cmsg.ptr,
            .controllen = @intCast(cmsg.len),
            // .control = null,
            // .controllen = 0,
            .flags = 0,
        };

        const len_sent = try posix.sendmsg(self.socket, &msg, 0);
        if (bytes.len != len_sent) {
            // Since we are in blocking mode, all bytes should be sent all at once.
            // Making sure, just in case.
            @panic("Failed to send all bytes");
        }
    }

    pub fn sendRequest(
        self: *@This(),
        object_id: u32,
        opcode: u16,
        args: []const u8,
        fds: []const posix.fd_t,
    ) !void {
        var buf: [256]u8 = undefined;
        var msg = Writer.init(&buf);
        try msg.u32le(object_id);
        try msg.u16le(opcode);
        try msg.u16le(@intCast(args.len + 8));
        try msg.bytesRaw(args);
        try self.sendBytesWithFds(msg.asSlice(), fds);
    }

    pub fn receiveEvent(self: *@This(), buffer: []u8) !usize {
        const len = try posix.read(self.socket, buffer);
        return len;
    }

    pub fn pollEvent(self: *@This(), buffer: []u8) !usize {
        const poll_fd = posix.pollfd{
            .fd = self.socket,
            .events = posix.POLL.IN,
            .revents = 0,
        };
        var poll_fds: [1]posix.pollfd = .{poll_fd};
        const res = try posix.poll(&poll_fds, -1);
        if (res == 0) return 0;
        return try self.receiveEvent(buffer);
    }
};

fn writeCmsg(
    buffer: []u8,
    fds: []const posix.fd_t,
) ![]const u8 {
    // if (fds.len == 0) return &.{};
    const SCM_RIGHTS = 0x01;

    // Structure of cmsghdr:
    // struct cmsghdr {
    //     socklen_t cmsg_len;   /* data byte count, including hdr */
    //     int       cmsg_level; /* originating protocol */
    //     int       cmsg_type;  /* protocol-specific type */
    //     /* followed by unsigned char cmsg_data[]; */
    // };

    var writer = Writer.init(buffer);
    const cmsg_hdr_len: u32 = 8 + 4 + 4;
    const data_len: u32 = @intCast(fds.len * @sizeOf(posix.fd_t));

    const cmsg_len: u64 = cmsg_hdr_len + data_len;
    const cmsg_level: u32 = posix.SOL.SOCKET;
    const cmsg_type: u32 = SCM_RIGHTS;

    try writer.u64le(cmsg_len);
    try writer.u32le(cmsg_level);
    try writer.u32le(cmsg_type);
    for (fds) |fd| {
        try writer.i32le(fd);
    }

    // const padded_len: usize = (cmsg_len + 8) & (~@as(usize, 7));
    // const padding_len = padded_len - cmsg_len;
    // const padding_bytes = [_]u8{ 0, 0, 0, 0, 0, 0, 0, 0 };
    // try writer.bytesRaw(padding_bytes[0..padding_len]);

    return writer.asSlice();
}
