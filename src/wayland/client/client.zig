const std = @import("std");

const imports = struct {
    const serialization = @import("../serialization.zig");
    const wl_proto = @import("../proto/_index.zig");
    const client_raw = @import("./raw.zig");
    const message = @import("./message.zig");
    const registry = @import("./registry.zig");
    const ids = @import("./ids.zig");
};

const Allocator = std.mem.Allocator;
const ClientRaw = imports.client_raw.ClientRaw;
const Writer = imports.serialization.Writer;
const Reader = imports.serialization.Reader;
const Message = imports.message.Message;
const Registry = imports.registry.Registry;
const Ids = imports.ids.Ids;

const wl_proto = imports.wl_proto;
const wl_display = wl_proto.wayland.wl_display;

pub const Globals = struct {
    wl_compositor: u32,
    wl_shm: u32,
    xdg_wm_base: u32,
};

pub const Client = struct {
    const id_wl_display: u32 = 1;
    const id_registry: u32 = 2;

    raw: ClientRaw,
    send_buffer: []u8,
    recv_buffer: []u8,
    recv_reader: Reader,

    ids: Ids = .{ .nextId = 3 },
    id_roundtrip_callback: ?u32 = null,

    registry: Registry,

    globals: ?Globals = null,

    id_wl_surface: ?u32 = null,
    id_xdg_surface: ?u32 = null,
    id_xdg_toplevel: ?u32 = null,

    pub fn init(allocator: Allocator, socket_path: []const u8, send_buffer: []u8, recv_buffer: []u8) !Client {
        const client = Client{
            .raw = try ClientRaw.init(socket_path),
            .send_buffer = send_buffer,
            .recv_buffer = recv_buffer,
            .recv_reader = Reader.init(recv_buffer),
            .registry = try Registry.init(allocator),
        };
        return client;
    }

    // --------- Send/Recv ---------

    fn sendRequest(
        self: *Client,
        object_id: u32,
        req: anytype,
    ) !void {
        var writer = Writer.init(self.send_buffer);
        try req.serialize(&writer);
        const opcode: u16 = @intFromEnum(req.*);
        const args = writer.asSlice();
        var fds: [64]std.posix.fd_t = undefined;
        const fds_len = req.getFds(&fds);
        const interface_name = getInterfaceName(@TypeOf(req));
        std.debug.print("< {s} object_id: {} opcode: {}\n", .{
            interface_name,
            object_id,
            opcode,
        });
        try self.raw.sendRequest(object_id, opcode, args, fds[0..fds_len]);
    }

    fn refillRecvBuffer(self: *Client) !usize {
        const len = try self.raw.pollEvent(self.recv_buffer);
        if (len == 0) return 0;
        self.recv_reader = Reader.init(self.recv_buffer[0..len]);
        return len;
    }

    fn recvMessage(self: *Client) !?Message {
        const msg = Message.parse(&self.recv_reader) catch |e| {
            if (e != error.EOF) {
                return e;
            }
            const len = try self.refillRecvBuffer();
            if (len == 0) return null;
            return try self.recvMessage();
        };
        std.debug.print("> {d} {d} {d}\n", .{ msg.object_id, msg.opcode, msg.args.len });
        return msg;
    }

    // --------- Events ---------

    fn dispatchEvents(self: *Client) !?Message {
        while (true) {
            const msg = try self.recvMessage() orelse continue;
            if (msg.object_id == @This().id_wl_display) {
                try self.handleWlDisplay(msg);
                return null;
            } else if (msg.object_id == @This().id_registry) {
                try self.registry.handleEvent(msg);
                return null;
            } else if (self.id_roundtrip_callback != null and msg.object_id == self.id_roundtrip_callback.?) {
                try self.handleRoundTrip(msg);
                return null;
            } else if (self.id_xdg_surface != null and msg.object_id == self.id_xdg_surface.?) {
                try self.handleXdgSurface(msg);
                return null;
            } else {
                return msg;
            }
        }
    }

    // --------- Round trip ---------

    fn initRoundTrip(self: *Client) !void {
        if (self.id_roundtrip_callback != null) {
            @panic("Round trip already pending");
        }
        const id = self.ids.newId();
        const req = wl_display.Request{
            .sync = .{ .callback = id },
        };
        try self.sendRequest(@This().id_wl_display, &req);
        self.id_roundtrip_callback = id;
    }

    fn handleRoundTrip(self: *Client, msg: Message) !void {
        if (self.id_roundtrip_callback == null) {
            return error.NoRoundTripActive;
        }
        const event = try wl_proto.wayland.wl_callback.Event.parse(msg.opcode, msg.args);
        switch (event) {
            .done => {
                std.debug.print("Round trip done {}\n", .{self.id_roundtrip_callback.?});
                self.id_roundtrip_callback = null;
            },
        }
    }

    fn isRoundTripPending(self: *const Client) bool {
        return self.id_roundtrip_callback != null;
    }

    fn waitForRoundTrip(self: *Client) !void {
        while (self.isRoundTripPending()) {
            _ = try self.dispatchEvents();
        }
    }

    fn doRoundTrip(self: *Client) !void {
        try self.initRoundTrip();
        try self.waitForRoundTrip();
    }

    // --------- Main ---------

    fn initRegistry(self: *Client) !void {
        std.debug.print("Init registry\n", .{});
        const req_get_registry = wl_display.Request{
            .get_registry = .{ .registry = @This().id_registry },
        };
        try self.sendRequest(@This().id_wl_display, &req_get_registry);

        try self.initRoundTrip();
        try self.waitForRoundTrip();

        self.globals = undefined;

        std.debug.print("Bind globals\n", .{});
        const reqs = try self.registry.bindGlobals(Globals, &self.globals.?, &self.ids, null);
        for (reqs.items) |*req| {
            try self.sendRequest(@This().id_registry, req);
        }
        std.debug.print("Globals: {d} {d} {d}\n", .{ self.globals.?.wl_compositor, self.globals.?.wl_shm, self.globals.?.xdg_wm_base });
    }

    fn initWindow(self: *@This()) !void {
        std.debug.print("init window\n", .{});

        self.id_wl_surface = self.ids.newId();
        const req_create_surface = wl_proto.wayland.wl_compositor.Request{
            .create_surface = .{ .id = self.id_wl_surface.? },
        };
        try self.sendRequest(self.globals.?.wl_compositor, &req_create_surface);
        std.debug.print("wl_surface: {}\n", .{self.id_wl_surface.?});

        const buffer_fd = try create_fd(640 * 480 * 4);
        const id_shm_pool = self.ids.newId();
        try self.sendRequest(self.globals.?.wl_shm, &wl_proto.wayland.wl_shm.Request{
            .create_pool = .{
                .id = id_shm_pool,
                .fd = buffer_fd,
                .size = 640 * 480 * 4,
            },
        });

        const id_buffer = self.ids.newId();
        try self.sendRequest(id_shm_pool, &wl_proto.wayland.wl_shm_pool.Request{
            .create_buffer = .{
                .id = id_buffer,
                .offset = 0,
                .width = 640,
                .height = 480,
                .stride = 640 * 4,
                .format = 0, // WL_SHM_FORMAT_ARGB8888
            },
        });

        std.debug.print("buffer: {}\n", .{id_buffer});

        self.id_xdg_surface = self.ids.newId();
        const req_get_xdg_surface = wl_proto.xdg_shell.xdg_wm_base.Request{
            .get_xdg_surface = .{ .id = self.id_xdg_surface.?, .surface = self.id_wl_surface.? },
        };
        try self.sendRequest(self.globals.?.xdg_wm_base, &req_get_xdg_surface);

        self.id_xdg_toplevel = self.ids.newId();
        const req_get_toplevel = wl_proto.xdg_shell.xdg_surface.Request{
            .get_toplevel = .{ .id = self.id_xdg_toplevel.? },
        };
        try self.sendRequest(self.id_xdg_surface.?, &req_get_toplevel);

        const req_set_title = wl_proto.xdg_shell.xdg_toplevel.Request{
            .set_title = .{ .title = "Hello, World!" },
        };
        try self.sendRequest(self.id_xdg_toplevel.?, &req_set_title);

        const req_attach = wl_proto.wayland.wl_surface.Request{
            .attach = .{
                .buffer = id_buffer,
                .x = 0,
                .y = 0,
            },
        };
        try self.sendRequest(self.id_wl_surface.?, &req_attach);

        const req_damage = wl_proto.wayland.wl_surface.Request{
            .damage = .{
                .x = 0,
                .y = 0,
                .width = 640,
                .height = 480,
            },
        };
        try self.sendRequest(self.id_wl_surface.?, &req_damage);

        const req_commit_ = wl_proto.wayland.wl_surface.Request{
            .commit = .{},
        };
        try self.sendRequest(self.id_wl_surface.?, &req_commit_);

        while (true) {
            const msg = try self.dispatchEvents() orelse continue;
            if (msg.object_id == self.globals.?.xdg_wm_base) {
                const ev = try wl_proto.xdg_shell.xdg_wm_base.Event.parse(msg.opcode, msg.args);
                if (ev == .ping) {
                    std.debug.print("ping\n", .{});
                    try self.sendRequest(msg.object_id, &wl_proto.xdg_shell.xdg_wm_base.Request{
                        .pong = .{ .serial = ev.ping.serial },
                    });
                }
            }
        }
    }

    // --------- Handlers ---------

    fn handleWlDisplay(self: *Client, msg_raw: Message) !void {
        _ = self; // autofix

        const msg = try wl_proto.wayland.wl_display.Event.parse(msg_raw.opcode, msg_raw.args);

        switch (msg) {
            .error_ => |value| {
                std.debug.print("error: {d} {d} {s}\n", .{
                    value.object_id,
                    value.code,
                    value.message,
                });
            },
            .delete_id => |value| {
                std.debug.print("delete_id: {}\n", .{value.id});
            },
        }
    }

    fn handleXdgSurface(self: *Client, msg_raw: Message) !void {
        const msg = try wl_proto.xdg_shell.xdg_surface.Event.parse(msg_raw.opcode, msg_raw.args);

        switch (msg) {
            .configure => |value| {
                std.debug.print("configure: {d}\n", .{value.serial});
                const req_ack_configure = wl_proto.xdg_shell.xdg_surface.Request{
                    .ack_configure = .{ .serial = value.serial },
                };
                try self.sendRequest(self.id_xdg_surface.?, &req_ack_configure);
            },
        }
    }

    pub fn run(
        self: *Client,
    ) !void {
        try self.initRegistry();
        try self.initWindow();
    }
};

fn getInterfaceName(comptime T: type) []const u8 {
    const type_name = @typeName(T);
    var first_dot: ?usize = null;
    var second_dot: ?usize = null;
    for (0..type_name.len) |i| {
        if (type_name[type_name.len - i - 1] == '.') {
            if (first_dot == null) {
                first_dot = type_name.len - i - 1;
            } else {
                second_dot = type_name.len - i - 1;
                break;
            }
        }
    }
    if (first_dot == null) {
        first_dot = type_name.len;
    }
    if (second_dot == null) {
        second_dot = 0;
    }
    return type_name[second_dot.? + 1 .. first_dot.?];
}

fn create_fd(size: u64) !std.posix.fd_t {
    const fd = try std.posix.memfd_create("zig-wayland", std.os.linux.MFD.CLOEXEC);
    try std.posix.ftruncate(fd, size);
    return fd;
}
