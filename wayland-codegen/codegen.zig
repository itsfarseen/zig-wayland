const std = @import("std");
const Allocator = std.mem.Allocator;
const libParser = @import("./parser.zig");

pub const Codegen = struct {
    code: std.ArrayList(u8),

    pub fn init(allocator: Allocator) !Codegen {
        const code = std.ArrayList(u8).init(allocator);
        return Codegen{ .code = code };
    }

    pub fn deinit(self: *Codegen) void {
        self.code.deinit();
    }

    pub fn clear(self: *Codegen) void {
        self.code.clearRetainingCapacity();
    }

    pub fn getWritten(self: *Codegen) []const u8 {
        return self.code.items;
    }

    pub fn generateCode(self: *Codegen, interface: *const libParser.Interface) ![]const u8 {
        self.clear();
        try self.genPreamble();
        try self.genInterface(interface);
        return self.getWritten();
    }

    pub fn print(self: *Codegen, comptime format: []const u8, args: anytype) !void {
        const writer = self.code.writer();
        try writer.print(format, args);
    }

    fn genPreamble(self: *Codegen) !void {
        try self.print(
            \\const fd_t = @import("std").posix.fd_t;
            \\const libSerde = @import("../../serialization.zig");
            \\const Reader = libSerde.Reader;
            \\const Writer = libSerde.Writer;
            \\
            \\
        , .{});
    }

    fn genInterface(self: *Codegen, interface: *const libParser.Interface) !void {
        if (interface.requests.items.len > 0) {
            try self.genRequests(interface.requests.items);
        }
        if (interface.events.items.len > 0) {
            try self.genEvents(interface.events.items);
        }
    }

    fn genRequests(self: *@This(), requests: []const libParser.ReqEv) !void {
        try self.genOpcodes("RequestOpcode", requests);
        try self.print(
            \\pub const Request = union(RequestOpcode) {{
            \\
        , .{});

        for (requests) |request| {
            try self.genReqEv(&request);
        }

        try self.genFds("Request", requests);

        var reqNeedsBuf = false;
        for (requests) |event| {
            for (event.args.items) |arg| {
                if (!std.mem.eql(u8, arg.type, "fd")) {
                    reqNeedsBuf = true;
                    break;
                }
            }
        }

        if (reqNeedsBuf) {
            try self.print(
                \\
                \\    pub fn serialize(self: *const Request, buf: *Writer) !void {{
                \\        switch (self.*) {{  
                \\
            , .{});
        } else {
            try self.print(
                \\
                \\    pub fn serialize(self: *const Request, buf: *Writer) !void {{
                \\        _ = buf; // suppress unused error
                \\        switch (self.*) {{  
                \\
            , .{});
        }

        for (requests) |request| {
            try self.genReqSerialize(&request);
        }

        try self.print(
            \\        }}
            \\    }}
            \\}};
            \\
            \\
        , .{});
    }

    fn genEvents(self: *@This(), events: []const libParser.ReqEv) !void {
        try self.genOpcodes("EventOpcode", events);

        try self.print(
            \\pub const Event = union(EventOpcode) {{
            \\
        , .{});

        for (events) |event| {
            try self.genReqEv(&event);
        }

        try self.genFds("Event", events);

        var evNeedsBuf = false;
        for (events) |event| {
            for (event.args.items) |arg| {
                if (!std.mem.eql(u8, arg.type, "fd")) {
                    evNeedsBuf = true;
                    break;
                }
            }
        }

        if (evNeedsBuf) {
            try self.print(
                \\
                \\    pub fn parse(opcode: u16, args: []const u8) !@This() {{
                \\        var buf = Reader.init(args);
                \\        switch (opcode) {{  
                \\
            , .{});
        } else {
            try self.print(
                \\
                \\    pub fn parse(opcode: u16, args: []const u8) !@This() {{
                \\        _ = args; // suppress unused error
                \\        switch (opcode) {{  
                \\
            , .{});
        }

        for (events) |event| {
            try self.genEvParse(&event);
        }

        try self.print(
            \\            else => return error.InvalidEvent,
            \\        }}
            \\    }}
            \\}};
            \\
        , .{});
    }

    fn genReqEv(self: *Codegen, request: *const libParser.ReqEv) !void {
        const req_name = fixIdent(request.name);
        try self.print(
            \\    {s}: struct {{
            \\
        , .{req_name});
        for (request.args.items) |arg| {
            // if (std.mem.eql(u8, arg.type, "fd")) continue;
            if (std.mem.eql(u8, arg.type, "new_id") and
                arg.interface == null)
            {
                try self.print(
                    \\        {s}_interface: []const u8,
                    \\        {s}_version: u32,
                    \\        {s}: {s},
                    \\
                ,
                    .{
                        fixIdent(arg.name),
                        fixIdent(arg.name),
                        fixIdent(arg.name),
                        mapType(arg.type),
                    },
                );
            } else {
                try self.print(
                    "        {s}: {s},\n",
                    .{ fixIdent(arg.name), mapType(arg.type) },
                );
            }
        }
        try self.print(
            \\    }},
            \\
        , .{});
    }

    fn genReqSerialize(self: *Codegen, request: *const libParser.ReqEv) !void {
        const req_name = fixIdent(request.name);
        if (request.args.items.len == 0) {
            try self.print(
                \\            RequestOpcode.{s} => {{}},
                \\
            , .{req_name});
        } else {
            try self.print(
                \\            RequestOpcode.{s} => |value| {{
                \\
            , .{req_name});
            for (request.args.items) |arg| {
                if (std.mem.eql(u8, arg.type, "fd")) continue;
                if (std.mem.eql(u8, arg.type, "new_id") and
                    arg.interface == null)
                {
                    try self.print(
                        \\                try buf.str(value.{s}_interface);
                        \\                try buf.u32le(value.{s}_version);
                        \\                try buf.u32le(value.{s});
                        \\
                    ,
                        .{
                            fixIdent(arg.name),
                            fixIdent(arg.name),
                            fixIdent(arg.name),
                        },
                    );
                } else {
                    try self.print(
                        "                try buf.{s}(value.{s});\n",
                        .{ rwFnName(arg.type), fixIdent(arg.name) },
                    );
                }
            }
            try self.print(
                \\            }},
                \\
            , .{});
        }
    }

    fn genEvParse(self: *Codegen, event: *const libParser.ReqEv) !void {
        const ev_name = fixIdent(event.name);
        try self.print(
            \\            @intFromEnum(EventOpcode.{s}) => {{
            \\                return .{{
            \\                    .{s} = .{{
            \\
        , .{ ev_name, ev_name });
        for (event.args.items) |arg| {
            if (std.mem.eql(u8, arg.type, "fd")) continue;
            try self.print(
                \\                        .{s} = try buf.{s}(),
                \\
            , .{ fixIdent(arg.name), rwFnName(arg.type) });
        }
        try self.print(
            \\                    }},
            \\                }};
            \\            }},
            \\
        , .{});
    }

    fn genOpcodes(self: *Codegen, name: []const u8, req_evs: []const libParser.ReqEv) !void {
        try self.print(
            \\pub const {s} = enum(u16) {{
            \\
        , .{name});
        for (req_evs, 0..) |req_ev, i| {
            const req_name = fixIdent(req_ev.name);
            try self.print(
                \\    {s} = {},
                \\
            , .{ req_name, i });
        }
        try self.print(
            \\}};
            \\
            \\
        , .{});
    }

    fn genFds(self: *Codegen, name: []const u8, req_evs: []const libParser.ReqEv) !void {
        var hasFds = false;
        for (req_evs) |req_ev| {
            for (req_ev.args.items) |arg| {
                if (std.mem.eql(u8, arg.type, "fd")) {
                    hasFds = true;
                    break;
                }
            }
        }

        if (!hasFds) {
            try self.print(
                \\    pub fn getFds(self: *const {s}, out: []fd_t) usize {{
                \\        _ = self;
                \\        _ = out;
                \\        return 0;
                \\    }}
                \\
            , .{name});
            return;
        }

        try self.print(
            \\
            \\    pub fn getFds(self: *const {s}, out: []fd_t) usize {{
            \\        switch (self.*) {{
            \\
        ,
            .{name},
        );
        var n: usize = 0;
        for (req_evs) |req_ev| {
            var req_has_fds = false;
            for (req_ev.args.items) |arg| {
                if (std.mem.eql(u8, arg.type, "fd")) {
                    req_has_fds = true;
                    break;
                }
            }
            if (!req_has_fds) continue;

            const req_name = fixIdent(req_ev.name);
            try self.print(
                \\            {s}Opcode.{s} => |value| {{
                \\
            , .{ name, req_name });
            for (req_ev.args.items) |arg| {
                if (!std.mem.eql(u8, arg.type, "fd")) continue;
                try self.print(
                    \\                out[{}] = value.{s};
                    \\
                , .{ n, fixIdent(arg.name) });
                n += 1;
            }
            try self.print(
                \\                return {};
                \\            }},
                \\
            , .{n});
        }
        try self.print(
            \\            else => return 0,
            \\        }}
            \\    }}
            \\
        , .{});
    }
};

fn mapType(wayland_type: []const u8) []const u8 {
    if (std.mem.eql(u8, wayland_type, "int")) {
        return "i32";
    } else if (std.mem.eql(u8, wayland_type, "uint")) {
        return "u32";
    } else if (std.mem.eql(u8, wayland_type, "fixed")) {
        return "i32";
    } else if (std.mem.eql(u8, wayland_type, "string")) {
        return "[]const u8";
    } else if (std.mem.eql(u8, wayland_type, "object")) {
        return "u32";
    } else if (std.mem.eql(u8, wayland_type, "new_id")) {
        return "u32";
    } else if (std.mem.eql(u8, wayland_type, "array")) {
        return "[]const u8";
    } else if (std.mem.eql(u8, wayland_type, "fd")) {
        return "fd_t";
    } else {
        @panic("Unsupported type");
    }
}

fn rwFnName(wayland_type: []const u8) []const u8 {
    if (std.mem.eql(u8, wayland_type, "int")) {
        return "i32le";
    } else if (std.mem.eql(u8, wayland_type, "uint")) {
        return "u32le";
    } else if (std.mem.eql(u8, wayland_type, "fixed")) {
        return "i32le";
    } else if (std.mem.eql(u8, wayland_type, "string")) {
        return "str";
    } else if (std.mem.eql(u8, wayland_type, "object")) {
        return "u32le";
    } else if (std.mem.eql(u8, wayland_type, "new_id")) {
        return "u32le";
    } else if (std.mem.eql(u8, wayland_type, "array")) {
        return "bytes";
    } else {
        @panic("Unsupported type");
    }
}

fn fixIdent(ident: []const u8) []const u8 {
    if (std.mem.eql(u8, ident, "type")) {
        return "type_";
    } else if (std.mem.eql(u8, ident, "error")) {
        return "error_";
    } else if (std.mem.eql(u8, ident, "union")) {
        return "union_";
    } else if (std.mem.eql(u8, ident, "const")) {
        return "const_";
    } else if (std.mem.eql(u8, ident, "var")) {
        return "var_";
    } else if (std.mem.eql(u8, ident, "pub")) {
        return "pub_";
    } else if (std.mem.eql(u8, ident, "fn")) {
        return "fn_";
    } else {
        return ident;
    }
}
