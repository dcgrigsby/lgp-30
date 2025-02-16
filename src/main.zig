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

//#region Mathematical operations

fn magnitude(operand: u32) u32 {
    // mask the sign bit, if 0/positive return magnitude portion
    if ((operand & 0b10000000000000000000000000000000) == 0)
        return operand & 0b01111111111111111111111111111111;

    return magnitude(negate(operand));
}

fn negate(operand: u32) u32 {
    // 1. Get the complement (flip bits)
    // 2. Complete the two's complement by adding 1
    return ~operand + 1;
}

//#endregion

//#region Utilities

fn checkForAdditionOverflow(accumulator: u32, operand: u32) bool {
    // check for overflows, which can only occur when the signs are the same

    // xor the bits, then mask all but the sign bit to see if 0 for same sign
    if (((accumulator ^ operand) & 0b10000000000000000000000000000000) == 0) {
        const accumulator_magnitude = magnitude(accumulator);
        const opperand_mag = magnitude(operand);
        if (accumulator_magnitude + opperand_mag >= 0b10000000000000000000000000000000)
            return true;
    }

    return false;
}

fn valueFromMemory(drum: *Drum, address: u12) u32 {
    return drum.memory[address >> 6][address & 0b111111];
}

fn valueToMemory(drum: *Drum, address: u12, value: u32) void {
    drum.memory[address >> 6][address & 0b111111] = value;
}

//#endregion

//#region Orders

pub fn add(drum: *Drum, address: u12) !void {
    const operand = valueFromMemory(drum, address);

    if (checkForAdditionOverflow(drum.accumulator, operand))
        return Error.Overflow;

    drum.accumulator +%= operand;
}

pub fn bringFromMembory(drum: *Drum, address: u12) void {
    drum.accumulator = valueFromMemory(drum, address);
}

pub fn clearAndStore(drum: *Drum, address: u12) void {
    holdAndStore(drum, address);
    valueToMemory(drum, address, 0);
}

pub fn holdAndStore(drum: *Drum, address: u12) void {
    drum.accumulator = valueFromMemory(drum, address);
}

pub fn subtract(drum: *Drum, address: u12) !void {
    const operand = valueFromMemory(drum, address);
    const negated_operand = negate(operand);

    if (checkForAdditionOverflow(drum.accumulator, negated_operand))
        return Error.Overflow;

    drum.accumulator +%= negated_operand;
}

//#endregion

// TODO: add subtract by negating the operand and then adding

//#region Main

pub fn main() !void {
    // var drum = std.mem.zeroes(Drum);
}

//#endregion

//#region Tests

// TODO use to and from

test "add" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;

    // same signs

    drum.accumulator = 0b00100000000000000000000000000000;
    drum.memory[0][0] = 0b00100000000000000000000000000000;
    try add(&drum, address);
    try std.testing.expectEqual(@as(u32, 0b01000000000000000000000000000000), drum.accumulator);

    // different signs

    // positive accumulator (6 at q=4), negative operand  (-6 at q=4)
    drum.accumulator = 0b00110000000000000000000000000000;
    drum.memory[0][0] = negate(0b00110000000000000000000000000000);
    try add(&drum, address);
    try std.testing.expectEqual(@as(u32, 0b00000000000000000000000000000000), drum.accumulator);

    // negative accumulator (-6 at q=4), positive operand (6 at q=4)
    drum.accumulator = negate(0b00110000000000000000000000000000);
    drum.memory[0][0] = 0b00110000000000000000000000000000;
    try add(&drum, address);
    try std.testing.expectEqual(@as(u32, 0b00000000000000000000000000000000), drum.accumulator);

    // overflow
    drum.accumulator = 0b01000000000000000000000000000000;
    drum.memory[0][0] = 0b01000000000000000000000000000000;
    try std.testing.expectError(Error.Overflow, add(&drum, address));
}

test "clearAndStore" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;

    valueToMemory(&drum, address, 0b01000000000000000000000000000000);

    clearAndStore(&drum, address);
    try std.testing.expectEqual(@as(u32, 0b01000000000000000000000000000000), drum.accumulator);
    try std.testing.expectEqual(@as(u32, 0b00000000000000000000000000000000), valueFromMemory(&drum, address));
}

test "holdAndStore" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;

    drum.memory[0][0] = 0b01000000000000000000000000000000;
    holdAndStore(&drum, address);
    try std.testing.expectEqual(@as(u32, 0b01000000000000000000000000000000), drum.accumulator);
}

test "subtract" {
    var drum = std.mem.zeroes(Drum);
    const address: u12 = 0;

    // same signs

    // positive accumulator (6 at q=4), negative operand  (-6 at q=4)
    drum.accumulator = 0b00110000000000000000000000000000;
    drum.memory[0][0] = 0b11010000000000000000000000000000;
    try add(&drum, address);
    try std.testing.expectEqual(@as(u32, 0b00000000000000000000000000000000), drum.accumulator);

    // different signs

    // positive accumulator (6 at q=4), negative operand  (-6 at q=4)
    drum.accumulator = 0b00110000000000000000000000000000;
    drum.memory[0][0] = 0b11010000000000000000000000000000;
    try subtract(&drum, address);
    try std.testing.expectEqual(@as(u32, 0b01100000000000000000000000000000), drum.accumulator);

    // negative accumulator (-6 at q=4), positive operand (6 at q=4)
    drum.accumulator = 0b11010000000000000000000000000000;
    drum.memory[0][0] = 0b00110000000000000000000000000000;
    try subtract(&drum, address);
    try std.testing.expectEqual(@as(u32, negate(0b01100000000000000000000000000000)), drum.accumulator);

    // overflow
    drum.accumulator = 0b01000000000000000000000000000000;
    drum.memory[0][0] = negate(0b01000000000000000000000000000000);
    try std.testing.expectError(Error.Overflow, subtract(&drum, address));
}

//#endregion
