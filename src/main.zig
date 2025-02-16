const std = @import("std");

//#region Types

const Drum = struct {
    accumulator: u32,
    instruction_register: u32,
    counter_register: u32,
    memory: [64][64]u32,
};

const Error = error{
    Overflow,
};

//#endregion

//#region Low level drum operations

fn getAccumulator(drum: *Drum) u32 {
    return drum.accumulator;
}

fn getMemory(drum: *Drum, address: u12) u32 {
    return drum.memory[address >> 6][address & 0b111111];
}

fn setAccumulator(drum: *Drum, value: u32) void {
    drum.accumulator = value;
}

fn setMemory(drum: *Drum, address: u12, value: u32) void {
    drum.memory[address >> 6][address & 0b111111] = value;
}

//#endregion

//#region Mathematical operations

fn checkForAdditionOverflow(accumulator: u32, operand: u32) bool {
    // check for overflows, which can only occur when the signs are the same

    // xor the bits, then mask all but the sign bit to see if 0 for same sign
    if (((accumulator ^ operand) & 0b10000000000000000000000000000000) == 0) {
        const accumulator_magnitude = magnitude(accumulator);
        const opperand_magnitude = magnitude(operand);
        if (accumulator_magnitude + opperand_magnitude >= 0b10000000000000000000000000000000)
            return true;
    }

    return false;
}

fn magnitude(operand: u32) u32 {
    // mask the sign bit, if 0/positive return magnitude portion
    if ((operand & 0b10000000000000000000000000000000) == 0)
        return operand & 0b01111111111111111111111111111111;

    return magnitude(
        negate(operand),
    );
}

fn negate(operand: u32) u32 {
    // 1. Get the complement (flip bits)
    // 2. Complete the two's complement by adding 1
    return ~operand + 1;
}

//#endregion

//#region Orders

pub fn add(drum: *Drum, address: u12) !void {
    const operand = getMemory(drum, address);

    const accumulator = getAccumulator(drum);

    if (checkForAdditionOverflow(accumulator, operand))
        return Error.Overflow;

    setAccumulator(
        drum,
        accumulator +% operand,
    );
}

pub fn bringFromMemory(drum: *Drum, address: u12) void {
    const value = getMemory(
        drum,
        address,
    );

    setAccumulator(
        drum,
        value,
    );
}

pub fn clearAndStore(drum: *Drum, address: u12) void {
    holdAndStore(
        drum,
        address,
    );

    setMemory(
        drum,
        address,
        0,
    );
}

pub fn holdAndStore(drum: *Drum, address: u12) void {
    const value = getMemory(drum, address);

    setAccumulator(
        drum,
        value,
    );
}

pub fn subtract(drum: *Drum, address: u12) !void {
    const operand = getMemory(
        drum,
        address,
    );

    const negated_operand = negate(operand);

    const accumulator = getAccumulator(drum);

    if (checkForAdditionOverflow(accumulator, negated_operand))
        return Error.Overflow;

    setAccumulator(
        drum,
        accumulator +% negated_operand,
    );
}

//#endregion

// TODO: add subtract by negating the operand and then adding

//#region Main

pub fn main() !void {
    // var drum = std.mem.zeroes(Drum);
}

//#endregion

//#region Tests

test "add: positive numbers should sum correctly" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;
    const value: u32 = 0b00100000000000000000000000000000;

    setAccumulator(
        &drum,
        value,
    );

    setMemory(
        &drum,
        address,
        value,
    );

    try add(
        &drum,
        address,
    );

    try std.testing.expectEqual(
        @as(u32, 0b01000000000000000000000000000000),
        getAccumulator(&drum),
    );
}

test "add: positive and negative numbers should cancel out" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;
    const positive: u32 = 0b00100000000000000000000000000000;
    const negative = negate(positive);

    setAccumulator(
        &drum,
        positive,
    );

    setMemory(
        &drum,
        address,
        negative,
    );

    try add(
        &drum,
        address,
    );

    try std.testing.expectEqual(
        @as(u32, 0),
        getAccumulator(&drum),
    );
}

test "add: negative and positive numbers should cancel out" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;
    const positive: u32 = 0b00100000000000000000000000000000;
    const negative = negate(positive);

    setAccumulator(
        &drum,
        negative,
    );

    setMemory(
        &drum,
        address,
        positive,
    );

    try add(
        &drum,
        address,
    );

    try std.testing.expectEqual(
        @as(u32, 0),
        getAccumulator(&drum),
    );
}

test "add: should error on overflow" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;
    const large_value: u32 = 0b01000000000000000000000000000000;

    setAccumulator(
        &drum,
        large_value,
    );

    setMemory(
        &drum,
        address,
        large_value,
    );

    try std.testing.expectError(
        Error.Overflow,
        add(&drum, address),
    );
}

test "clearAndStore: should copy to accumulator and clear memory" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;

    const value: u32 = 0b01000000000000000000000000000000;
    const zero: u32 = 0b00000000000000000000000000000000;

    setMemory(
        &drum,
        address,
        value,
    );

    clearAndStore(
        &drum,
        address,
    );

    try std.testing.expectEqual(
        value,
        getAccumulator(&drum),
    );

    try std.testing.expectEqual(
        zero,
        getMemory(&drum, address),
    );
}

test "holdAndStore: should copy to accumulator and preserve memory" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;

    const value: u32 = 0b01000000000000000000000000000000;

    setMemory(&drum, address, value);

    holdAndStore(&drum, address);

    try std.testing.expectEqual(
        value,
        getAccumulator(&drum),
    );

    try std.testing.expectEqual(
        value,
        getMemory(&drum, address),
    );
}

test "subtract: same signs should give correct difference" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;

    const value: u32 = 0b00100000000000000000000000000000;
    const negative = negate(value);

    setAccumulator(
        &drum,
        value,
    );

    setMemory(
        &drum,
        address,
        value,
    );

    try subtract(
        &drum,
        address,
    );

    try std.testing.expectEqual(
        @as(u32, 0b00000000000000000000000000000000), // 0
        getAccumulator(&drum),
    );

    setAccumulator(
        &drum,
        negative,
    );

    setMemory(
        &drum,
        address,
        negative,
    );

    try subtract(
        &drum,
        address,
    );

    try std.testing.expectEqual(
        @as(u32, 0b00000000000000000000000000000000),
        getAccumulator(&drum),
    );
}

test "subtract: positive minus negative should give correct sum" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;

    const value: u32 = 0b00100000000000000000000000000000;
    const negative = negate(value);
    const double_value: u32 = 0b01000000000000000000000000000000;

    setAccumulator(
        &drum,
        value,
    );

    setMemory(
        &drum,
        address,
        negative,
    );

    try subtract(
        &drum,
        address,
    );

    try std.testing.expectEqual(
        double_value,
        getAccumulator(&drum),
    );
}

test "subtract: negative minus positive should give correct negative sum" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;

    const value: u32 = 0b00100000000000000000000000000000;
    const negative = negate(value);
    const double_value: u32 = 0b01000000000000000000000000000000;

    setAccumulator(
        &drum,
        negative,
    );

    setMemory(
        &drum,
        address,
        value,
    );

    try subtract(
        &drum,
        address,
    );

    try std.testing.expectEqual(
        negate(double_value),
        getAccumulator(&drum),
    );
}

test "subtract: should error on overflow" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;

    const max_value: u32 = 0b01000000000000000000000000000000;
    const min_value = negate(max_value);

    setAccumulator(
        &drum,
        max_value,
    );

    setMemory(
        &drum,
        address,
        min_value,
    );

    try std.testing.expectError(
        Error.Overflow,
        subtract(&drum, address),
    );
}

//#endregion
