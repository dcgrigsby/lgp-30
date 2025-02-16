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

fn negate(operand: u32) u32 {
    // 1. Get the complement (flip bits)
    // 2. Complete the two's complement by adding 1
    return ~operand + 1;
}

fn magnitude(operand: u32) u32 {
    // mask the sign bit, if 0/positive return magnitude portion
    if ((operand & 0b10000000000000000000000000000000) == 0)
        return operand & 0b01111111111111111111111111111111;

    return magnitude(negate(operand));
}

//#endregion

//#region Drum operations

pub fn bring(drum: *Drum, address: u12) void {
    drum.accumulator = drum.memory[address >> 6][address & 0x3F];
}

pub fn add(drum: *Drum, address: u12) !void {
    const operand = drum.memory[address >> 6][address & 0b111111];

    // check for overflows, which can only occur when the signs are the same

    // xor the bits, then mask all but the sign bit to see if 0 for same sign
    if (((drum.accumulator ^ operand) & 0b10000000000000000000000000000000) == 0) {
        const accumulator_magnitude = magnitude(drum.accumulator);
        const opperand_mag = magnitude(operand);
        if (accumulator_magnitude + opperand_mag >= 0b10000000000000000000000000000000)
            return Error.Overflow;
    }

    drum.accumulator +%= operand;
}

//#endregion

// TODO: add subtract by negating the operand and then adding

//#region Main

pub fn main() !void {
    // var drum = std.mem.zeroes(Drum);
}

//#endregion

//#region Tests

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
    drum.memory[0][0] = 0b11010000000000000000000000000000;
    try add(&drum, address);
    try std.testing.expectEqual(@as(u32, 0b00000000000000000000000000000000), drum.accumulator);

    // negative accumulator (-6 at q=4), positive operand (6 at q=4)
    drum.accumulator = 0b11010000000000000000000000000000;
    drum.memory[0][0] = 0b00110000000000000000000000000000;
    try add(&drum, address);
    try std.testing.expectEqual(@as(u32, 0b00000000000000000000000000000000), drum.accumulator);

    // overflow
    drum.accumulator = 0b01000000000000000000000000000000;
    drum.memory[0][0] = 0b01000000000000000000000000000000;
    try std.testing.expectError(Error.Overflow, add(&drum, address));
}

//#endregion
