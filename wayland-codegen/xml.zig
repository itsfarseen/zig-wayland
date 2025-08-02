const std = @import("std");

const XmlToken = union(enum) {
    StartTag: struct {
        name: []const u8,
        attributes: std.StringHashMap([]const u8),
    },
    EndTag: []const u8,
    Text: []const u8,
};

pub const XmlError = error{
    UnexpectedEnd,
    InvalidCharacter,
    OutOfMemory,
    UnfinishedStartTag,
    UnfinishedAttribute,
    UnfinishedAttributeValue,
    UnfinishedEndTag,
};

pub const XmlParser = struct {
    buffer: []const u8,
    index: usize,
    allocator: std.mem.Allocator,

    pub fn init(buffer: []const u8, allocator: std.mem.Allocator) XmlParser {
        return XmlParser{
            .buffer = buffer,
            .index = 0,
            .allocator = allocator,
        };
    }

    pub fn peek(self: *XmlParser) ?u8 {
        return if (self.index < self.buffer.len) self.buffer[self.index] else null;
    }

    fn isEnd(self: *const XmlParser) bool {
        return self.index >= self.buffer.len;
    }

    fn readTill(self: *XmlParser, char: u8) ?[]const u8 {
        const start = self.index;
        while (self.index < self.buffer.len) : (self.index += 1) {
            if (self.buffer[self.index] == char) {
                const result = self.buffer[start..self.index];
                return result;
            }
        }
        return null; // Reached end of input without finding the character
    }

    pub fn nextToken(self: *XmlParser) XmlError!?XmlToken {
        const c = self.peek() orelse return null;
        switch (c) {
            '<' => {
                self.index += 1;
                const c1 = self.peek() orelse return XmlError.UnexpectedEnd;
                switch (c1) {
                    '/' => return try self.parseEndTag(),
                    '?', '!' => {
                        _ = self.readTill('>');
                        self.index += 1;
                        return try self.nextToken();
                    },
                    else => return try self.parseStartTag(),
                }
            },

            else => return try self.parseText(),
        }
    }

    fn parseStartTag(self: *XmlParser) XmlError!XmlToken {
        var attributes = std.StringHashMap([]const u8).init(self.allocator);
        errdefer attributes.deinit();

        self.skipWhitespace();
        const tag_name = try self.parseAttrName();
        try self.parseAttrs(&attributes);

        return XmlToken{ .StartTag = .{ .name = tag_name, .attributes = attributes } };
    }

    fn parseAttrs(self: *XmlParser, attributes: *std.StringHashMap([]const u8)) XmlError!void {
        while (true) {
            self.skipWhitespace();
            switch (self.peek() orelse return XmlError.UnfinishedStartTag) {
                '>' => {
                    self.index += 1;
                    return;
                },
                '/' => {
                    self.index += 1;
                    try self.expectChar('>');
                    return;
                },
                else => try self.parseAttr(attributes),
            }
        }
    }

    fn parseAttr(self: *XmlParser, attributes: *std.StringHashMap([]const u8)) XmlError!void {
        const name = try self.parseAttrName();
        try self.expectChar('=');
        const value = try self.parseAttrValue();
        attributes.put(name, value) catch return XmlError.OutOfMemory;
    }

    fn parseAttrName(self: *XmlParser) XmlError![]const u8 {
        const start = self.index;
        while (self.peek()) |c| {
            if (std.ascii.isWhitespace(c) or c == '=' or c == '>') break;
            self.index += 1;
        }
        if (start == self.index) return XmlError.InvalidCharacter;
        return self.buffer[start..self.index];
    }

    fn parseAttrValue(self: *XmlParser) XmlError![]const u8 {
        const quote = self.peek() orelse return XmlError.UnfinishedAttribute;
        if (quote != '"' and quote != '\'') return XmlError.InvalidCharacter;
        self.index += 1;
        const start = self.index;
        while (self.peek()) |c| {
            if (c == quote) break;
            self.index += 1;
        }
        if (self.isEnd()) return XmlError.UnfinishedAttributeValue;
        const value = self.buffer[start..self.index];
        self.index += 1; // Skip closing quote
        return value;
    }

    fn expectChar(self: *XmlParser, expected: u8) XmlError!void {
        if (self.peek() != expected) return XmlError.InvalidCharacter;
        self.index += 1;
    }

    fn parseEndTag(self: *XmlParser) XmlError!XmlToken {
        self.index += 1; // Skip '/'
        const name = self.readTill('>') orelse return XmlError.UnfinishedEndTag;
        self.index += 1;
        return XmlToken{ .EndTag = name };
    }

    fn parseText(self: *XmlParser) XmlError!XmlToken {
        const text = self.readTill('<') orelse self.buffer[self.index..];
        return XmlToken{ .Text = text };
    }

    fn skipWhitespace(self: *XmlParser) void {
        while (!self.isEnd() and std.ascii.isWhitespace(self.buffer[self.index])) {
            self.index += 1;
        }
    }
};
