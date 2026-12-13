// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 OKcontract Pte. Ltd.
const std = @import("std");
const z = @import("zean");
const f = @import("fixtures.zig");
const shared = @import("cases/shared.zig");

const byte = f.obj(&.{ .{ "kind", f.s("int") }, .{ "bits", f.n("8") }, .{ "signedness", f.s("unsigned") } });
const flag = f.derive(&byte, &.{f.set("/bits", f.n("1"))});
const count = f.derive(&byte, &.{f.set("/bits", f.n("3"))});
const pair = f.obj(&.{
    .{ "kind", f.s("overflowPair") },
    .{ "layout", f.obj(&.{ .{ "kind", f.s("abi") }, .{ "bytes", f.n("2") }, .{ "alignment", f.n("1") } }) },
    .{ "fields", f.arr(&.{
        f.obj(&.{ .{ "index", f.n("0") }, .{ "offset", f.n("0") }, .{ "type", byte } }),
        f.obj(&.{ .{ "index", f.n("1") }, .{ "offset", f.n("1") }, .{ "type", flag } }),
    }) },
});
fn ref(index: []const u8) f.Value {
    return f.obj(&.{ .{ "kind", f.s("instruction") }, .{ "index", f.n(index) } });
}
// Neither projection is consumed. The operation must still execute.
const add = f.derive(&shared.air_memory_program_2_input_13, &.{
    f.set("/sourceValidity/slices", f.arr(&.{})),
    f.set("/signature/parameters", f.arr(&.{ byte, byte })),
    f.set("/signature/returnType", byte),
    f.set("/body", f.arr(&.{ f.n("0"), f.n("1"), f.n("2"), f.n("3") })),
    f.set("/instructions", f.arr(&.{
        f.obj(&.{ .{ "index", f.n("0") }, .{ "tag", f.s("arg") }, .{ "type", byte }, .{ "payloadVisited", f.b(true) }, .{ "zirParameterIndex", f.n("0") } }),
        f.obj(&.{ .{ "index", f.n("1") }, .{ "tag", f.s("arg") }, .{ "type", byte }, .{ "payloadVisited", f.b(true) }, .{ "zirParameterIndex", f.n("1") } }),
        f.obj(&.{ .{ "index", f.n("2") }, .{ "tag", f.s("add_with_overflow") }, .{ "type", pair }, .{ "payloadVisited", f.b(true) }, .{ "lhs", ref("0") }, .{ "rhs", ref("1") } }),
        f.obj(&.{ .{ "index", f.n("3") }, .{ "tag", f.s("ret") }, .{ "type", f.obj(&.{.{ "kind", f.s("noreturn") }}) }, .{ "payloadVisited", f.b(true) }, .{ "operand", ref("0") } }),
    })),
});
const shift = f.derive(&add, &.{ f.set("/instructions/2/tag", f.s("shl_with_overflow")), f.set("/signature/parameters/1", count), f.set("/instructions/1/type", count) });

pub fn controls() !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var ctx: z.common.Context = .{ .allocator = arena.allocator() };
    for ([_]f.Value{
        add,
        f.derive(&add, &.{f.set("/instructions/2/tag", f.s("sub_with_overflow"))}),
        f.derive(&add, &.{f.set("/instructions/2/tag", f.s("mul_with_overflow"))}),
        shift,
    }, [_][]const u8{ ".add", ".sub", ".mul", ".shl" }) |input, op| {
        const program = try z.air.decode(&ctx, try f.load(ctx.allocator, input), .memory);
        for ([_][]const u8{ "false", "true" }) |projection| {
            const expected = try ctx.fmt("(.withOverflow {s} {s} (.local 0) (.local 1))", .{ op, projection });
            try std.testing.expect(std.mem.find(u8, program, expected) != null);
        }
    }
    for ([_]f.Value{
        f.derive(&add, &.{f.set("/instructions/2/type/layout/bytes", f.n("3"))}),
        f.derive(&add, &.{f.set("/instructions/2/type/fields/1/offset", f.n("0"))}),
        f.derive(&add, &.{f.set("/instructions/2/type/fields/1/type", byte)}),
        f.derive(&add, &.{f.set("/instructions/2/type/fields/0/type/signedness", f.s("signed"))}),
        f.derive(&add, &.{f.set("/instructions/2/tag", f.s("shl_with_overflow"))}),
        f.derive(&add, &.{f.set("/instructions/2/rhs/index", f.n("2"))}),
        f.derive(&add, &.{f.remove("/instructions/2/lhs")}),
        f.derive(&add, &.{f.set("/instructions/3/operand/index", f.n("2"))}),
    }) |input| try std.testing.expectError(error.InvalidInput, z.air.decode(&ctx, try f.load(ctx.allocator, input), .calls));
}
