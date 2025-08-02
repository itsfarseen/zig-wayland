const std = @import("std");
const Allocator = std.mem.Allocator;
const Message = @import("message.zig").Message;
const wl_registry = @import("../proto/wayland/_index.zig").wl_registry;
const Event = wl_registry.Event;
const Request = wl_registry.Request;

const Ids = @import("ids.zig").Ids;

pub const Registry = struct {
    pub const Global = struct {
        name: u32,
        version: u32,
    };

    pub const BindError = error{
        MissingGlobal,
    };

    pub const BindErrorDetails = struct {
        missingGlobal: ?[]const u8 = null,
    };

    allocator: Allocator,
    globals: std.StringHashMap(Global),
    globals_reverse: std.AutoHashMap(u32, []const u8),

    pub fn init(allocator: Allocator) !Registry {
        return .{
            .allocator = allocator,
            .globals = std.StringHashMap(Global).init(allocator),
            .globals_reverse = std.AutoHashMap(u32, []const u8).init(allocator),
        };
    }

    pub fn deinit(self: *Registry) void {
        freeAll(self.globals.keyIterator(), self.allocator);
        self.globals.deinit();
        freeAll(self.globals.valueIterator(), self.allocator);
        self.globals_reverse.deinit();
    }

    pub fn getGlobal(self: *const Registry, name: []const u8) ?Global {
        return self.globals.get(name);
    }

    pub fn handleEvent(self: *Registry, msg: Message) !void {
        const event = try Event.parse(msg.opcode, msg.args);
        switch (event) {
            .global => |value| {
                try self.globals.put(value.interface, .{
                    .name = value.name,
                    .version = value.version,
                });
                try self.globals_reverse.put(value.name, value.interface);
            },
            .global_remove => |value| {
                if (self.globals_reverse.get(value.name)) |interface| {
                    _ = self.globals.remove(interface);
                }
            },
        }
    }

    pub fn bindGlobals(self: *const Registry, comptime T: type, out: *T, ids: *Ids, error_out: ?*BindErrorDetails) !std.ArrayList(Request) {
        var reqs = std.ArrayList(Request).init(self.allocator);

        if (error_out) |v| v.* = .{};

        const struct_info = @typeInfo(T).Struct;
        inline for (struct_info.fields) |field| {
            const global = self.getGlobal(field.name);
            if (global == null) {
                if (error_out) |v| v.missingGlobal = field.name;
                return error.MissingGlobal;
            }
            const id = ids.newId();
            try reqs.append(Request{
                .bind = .{
                    .name = global.?.name,
                    .id = id,
                    .id_interface = field.name,
                    .id_version = global.?.version,
                },
            });
            @field(out, field.name) = id;
        }

        return reqs;
    }
};

fn freeAll(iter: anytype, allocator: Allocator) void {
    while (iter.next()) |v| {
        allocator.free(v);
    }
}
