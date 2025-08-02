const std = @import("std");
const libXml = @import("./xml.zig");
const XmlParser = libXml.XmlParser;
const XmlToken = libXml.XmlToken;
const XmlError = libXml.XmlError;

pub const Interface = struct {
    name: []const u8,
    version: u32,
    requests: std.ArrayList(ReqEv),
    events: std.ArrayList(ReqEv),
};

pub const ReqEv = struct {
    name: []const u8,
    args: std.ArrayList(Arg),
};

pub const Arg = struct {
    name: []const u8,
    type: []const u8,
    interface: ?[]const u8 = null,
    summary: ?[]const u8 = null,
};

pub fn parse(allocator: std.mem.Allocator, xml_parser: *XmlParser) !std.ArrayList(Interface) {
    var parser = xml_parser;

    var interfaces = std.ArrayList(Interface).init(allocator);
    errdefer interfaces.deinit();

    var current_interface: ?*Interface = null;
    var current_request: ?*ReqEv = null;
    var current_event: ?*ReqEv = null;

    while (try parser.nextToken()) |token| {
        switch (token) {
            .StartTag => |start_tag| {
                if (std.mem.eql(u8, start_tag.name, "interface")) {
                    const interface = try interfaces.addOne();
                    interface.* = .{
                        .name = try allocator.dupe(u8, start_tag.attributes.get("name") orelse return error.MissingInterfaceName),
                        .version = try std.fmt.parseInt(u32, start_tag.attributes.get("version") orelse "1", 10),
                        .requests = std.ArrayList(ReqEv).init(allocator),
                        .events = std.ArrayList(ReqEv).init(allocator),
                    };
                    current_interface = interface;
                } else if (std.mem.eql(u8, start_tag.name, "request")) {
                    if (current_interface) |interface| {
                        const request = try interface.requests.addOne();
                        request.* = .{
                            .name = try allocator.dupe(u8, start_tag.attributes.get("name") orelse return error.MissingRequestName),
                            .args = std.ArrayList(Arg).init(allocator),
                        };
                        current_request = request;
                    }
                } else if (std.mem.eql(u8, start_tag.name, "event")) {
                    if (current_interface) |interface| {
                        const event = try interface.events.addOne();
                        event.* = .{
                            .name = try allocator.dupe(u8, start_tag.attributes.get("name") orelse return error.MissingEventName),
                            .args = std.ArrayList(Arg).init(allocator),
                        };
                        current_event = event;
                    }
                } else if (std.mem.eql(u8, start_tag.name, "arg")) {
                    const arg = Arg{
                        .name = try allocator.dupe(u8, start_tag.attributes.get("name") orelse return error.MissingArgName),
                        .type = try allocator.dupe(u8, start_tag.attributes.get("type") orelse return error.MissingArgType),
                        .summary = if (start_tag.attributes.get("summary")) |summary| try allocator.dupe(u8, summary) else null,
                        .interface = if (start_tag.attributes.get("interface")) |interface| try allocator.dupe(u8, interface) else null,
                    };
                    if (current_request) |request| {
                        try request.args.append(arg);
                    } else if (current_event) |event| {
                        try event.args.append(arg);
                    }
                }
            },
            .EndTag => |end_tag| {
                if (std.mem.eql(u8, end_tag, "interface")) {
                    current_interface = null;
                } else if (std.mem.eql(u8, end_tag, "request")) {
                    current_request = null;
                } else if (std.mem.eql(u8, end_tag, "event")) {
                    current_event = null;
                }
            },
            .Text => |text| {
                _ = text;
            },
        }
    }

    return interfaces;
}
