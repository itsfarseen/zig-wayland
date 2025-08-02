const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});

    const optimize = b.standardOptimizeOption(.{});

    const exe = b.addExecutable(.{
        .name = "wayland-window",
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    exe.step.dependOn(&codegen(b, target, optimize).step);

    b.installArtifact(exe);

    // exe.linkLibC();
    // exe.linkSystemLibrary("wayland-client");
    // exe.addCSourceFile(.{ .file = b.path("wayland-protocols/xdg-shell.c") });
    // exe.addIncludePath(b.path("wayland-protocols"));

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&run_cmd.step);
}

fn codegen(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode) *std.Build.Step.Run {
    const codegen_folder = "wayland-codegen";
    const xml_folder = "wayland-xml";
    const out_folder = "src/wayland/proto";

    const exe = b.addExecutable(.{
        .name = codegen_folder,
        .root_source_file = b.path(
            std.fs.path.join(b.allocator, &.{ codegen_folder, "main.zig" }) catch unreachable,
        ),
        .target = target,
        .optimize = optimize,
    });

    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.addArgs(&.{ xml_folder, out_folder });
    return run_cmd;
}
