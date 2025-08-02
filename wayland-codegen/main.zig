const std = @import("std");
const posix = std.posix;
const mem = std.mem;
const net = std.net;

const Allocator = std.mem.Allocator;

const libCodegen = @import("codegen.zig");
const libParser = @import("parser.zig");
const libXml = @import("xml.zig");

fn readFile(allocator: std.mem.Allocator, path: []const u8) ![]const u8 {
    const f = try std.fs.cwd().realpathAlloc(
        allocator,
        ".",
    );
    std.debug.print("Reading file: {s} {s}\n", .{ f, path });
    const file = try std.fs.cwd().openFile(path, .{
        .mode = .read_only,
    });
    defer file.close();

    return try file.readToEndAlloc(
        allocator,
        try std.math.powi(usize, 1024, 3),
    );
}

fn parseXml(allocator: Allocator, filename: []const u8) !std.ArrayList(libParser.Interface) {
    const contents = try readFile(allocator, filename);
    var xml_parser = libXml.XmlParser.init(
        contents,
        allocator,
    );
    return try libParser.parse(
        allocator,
        &xml_parser,
    );
}

pub fn main() !void {
    const allocator = std.heap.page_allocator;

    const args = try std.process.argsAlloc(allocator);

    const xml_dir = args[1];
    const out_dir = args[2];

    var codegen = try libCodegen.Codegen.init(allocator);

    var xml_dir_handle = try std.fs.cwd().openDir(xml_dir, .{ .iterate = true });
    defer xml_dir_handle.close();

    var files: std.ArrayList([]const u8) = std.ArrayList([]const u8).init(allocator);
    defer files.deinit();

    var xml_dir_iter = xml_dir_handle.iterate();
    while (try xml_dir_iter.next()) |entry| {
        if (entry.kind == .file and std.mem.endsWith(u8, entry.name, ".xml")) {
            try files.append(try std.fs.path.join(
                allocator,
                &.{ xml_dir, entry.name },
            ));
        }
    }

    const proto_folder = out_dir;
    try std.fs.cwd().makePath(proto_folder);

    const proto_index_code = try generateProtoIndex(&codegen, files.items);
    const proto_index_path = try std.fmt.allocPrint(
        allocator,
        "{s}/_index.zig",
        .{proto_folder},
    );
    try writeFile(proto_index_path, proto_index_code);

    for (files.items) |file| {
        const interfaces = try parseXml(
            allocator,
            file,
        );

        const stem = std.fs.path.stem(file);
        const folder = try std.fmt.allocPrint(
            allocator,
            "./src/wayland/proto/{s}",
            .{stem},
        );
        try std.fs.cwd().makePath(folder);

        for (interfaces.items) |interface| {
            const code = try codegen.generateCode(&interface);

            const code_path = try std.fmt.allocPrint(
                allocator,
                "{s}/{s}.zig",
                .{ folder, interface.name },
            );

            try writeFile(code_path, code);
        }

        const index_code = try generateIndex(&codegen, interfaces.items);
        const index_path = try std.fmt.allocPrint(
            allocator,
            "{s}/_index.zig",
            .{folder},
        );
        try writeFile(index_path, index_code);
    }
}

fn generateIndex(codegen: *libCodegen.Codegen, interfaces: []const libParser.Interface) ![]const u8 {
    codegen.clear();
    for (interfaces) |interface| {
        try codegen.print(
            \\pub const {s} = @import("./{s}.zig");
            \\
        ,
            .{ interface.name, interface.name },
        );
    }
    return codegen.getWritten();
}

fn generateProtoIndex(codegen: *libCodegen.Codegen, files: []const []const u8) ![]const u8 {
    codegen.clear();
    for (files) |file| {
        const stem = std.fs.path.stem(file);
        try codegen.print(
            \\pub const {s} = @import("./{s}/_index.zig");
            \\
        ,
            .{ stem, stem },
        );
    }
    return codegen.getWritten();
}

fn writeFile(path: []const u8, contents: []const u8) !void {
    const file = try std.fs.cwd().createFile(
        path,
        .{},
    );
    defer file.close();
    std.debug.print("Writing: {s}\n", .{path});
    try file.writeAll(contents);
}
