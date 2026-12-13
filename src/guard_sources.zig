// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 OKcontract Pte. Ltd.
//! Retained sources for inline slice guards and the default panic boundary.
const std = @import("std");
const c = @import("common.zig");
const files = @import("files.zig");
const default_panic = @import("default_panic.zig");

pub const Identities = std.StringHashMapUnmanaged(struct { sha: [64]u8, size: usize });

pub const Sources = struct {
    directory: []const u8,
    inventory: ?c.Value,
    checked: Identities = .empty,

    fn retain(self: *Sources, ctx: *c.Context, io: std.Io, file: []const u8) !void {
        if (self.checked.contains(file)) return;
        const inventory = self.inventory orelse return ctx.fail("missing captured source inventory for {s}", .{file});
        const identity = c.get(inventory, file) orelse return ctx.fail("source {s} is outside the capture inventory", .{file});
        const path = try files.closureMember(ctx, io, self.directory, file);
        const bytes = try ctx.read(io, path, 64 * 1024 * 1024);
        defer ctx.allocator.free(bytes);
        const sha = c.digest(bytes);
        if (!c.stringIs(identity, &sha)) return ctx.fail("source {s} differs from the capture inventory", .{file});
        try self.checked.put(ctx.allocator, file, .{ .sha = sha, .size = bytes.len });
    }

    pub fn forRecord(self: *Sources, ctx: *c.Context, io: std.Io, record: c.Value) !*const Identities {
        for (try ctx.array(try ctx.field(record, "instructions"))) |inst| {
            if (!try default_panic.matches(ctx, inst)) continue;
            try self.retain(ctx, io, default_panic.file);
            try ctx.require(std.mem.eql(u8, &self.checked.get(default_panic.file).?.sha, default_panic.digest), "default panic source identity mismatch");
            break;
        }
        const owner = try ctx.str(try ctx.field(record, "sourceFile"));
        const validity = try ctx.field(record, "sourceValidity");
        const guards = try ctx.array(try ctx.field(validity, "slices"));
        try ctx.require(guards.len <= 512, "unsupported memory source-validity inventory");
        for (guards) |guard| {
            const source = try ctx.field(guard, "source");
            const file = try ctx.str(try ctx.field(source, "file"));
            if (!std.mem.eql(u8, owner, file)) try self.retain(ctx, io, file);
        }
        return &self.checked;
    }

    pub fn revalidate(self: *const Sources, ctx: *c.Context, io: std.Io) !void {
        var entries = self.checked.iterator();
        while (entries.next()) |entry| {
            const path = try files.closureMember(ctx, io, self.directory, entry.key_ptr.*);
            const sha = try @import("runtime.zig").fileDigest(ctx, io, path);
            if (!std.mem.eql(u8, &sha, &entry.value_ptr.sha)) return ctx.fail("source {s} changed during translation", .{entry.key_ptr.*});
        }
    }
};
