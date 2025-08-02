const std = @import("std");

pub fn create_fd(size: u64) !std.posix.fd_t {
    const fd = try std.posix.memfd_create("zig-wayland", std.os.linux.MFD.CLOEXEC);
    try std.posix.ftruncate(fd, size);
    return fd;
}
