// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 OKcontract Pte. Ltd.
//! The terminal panic boundary is specific to the pinned Zig 0.17.1 library.
const c = @import("common.zig");

pub const file = "debug.zig";
pub const digest = "98e84c2194011077e8b8156cb3b2cb7b310a08dd34f396ee3654c102796e8f59";

pub fn matches(ctx: *c.Context, inst: c.Value) c.Error!bool {
    if (!c.tag(inst, "tag", "call")) return false;
    const callee = c.get(inst, "callee") orelse return false;
    const identity = c.get(callee, "identity") orelse return false;
    if (!c.tag(identity, "name", "debug.defaultPanic")) return false;
    try ctx.fields(inst, "index tag payloadVisited type callee arguments");
    try ctx.fields(callee, "kind identity");
    try ctx.fields(identity, "name sourceFile sourceSha256");
    try ctx.require(c.tag(callee, "kind", "function") and c.tag(identity, "sourceFile", file) and c.tag(identity, "sourceSha256", digest), "unrecognized default panic declaration");
    const result = try ctx.field(inst, "type");
    try ctx.fields(result, "kind");
    try ctx.require(c.flag(inst, "payloadVisited", true) and c.tag(result, "kind", "noreturn"), "default panic must be a visited noreturn call");
    const args = try ctx.array(try ctx.field(inst, "arguments"));
    try ctx.require(args.len == 2 and c.tag(args[0], "kind", "constantPanicMessage") and c.tag(args[1], "kind", "nullTraceAddress"), "panic requires a constant message and null trace address captured with the updated --fresh-air toolchain");
    for (args) |arg| try ctx.fields(arg, "kind");
    return true;
}
