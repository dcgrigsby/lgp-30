const std = @import("std");

const Error = error{
    Overflow,
};

const Drum = struct {
    accumulator: u32,
    instruction_register: u32,
    counter_register: u32,
    memory: [64][64]u32,
};

pub fn bring(drum: *Drum, address: u12) void {
    drum.accumulator = drum.memory[address >> 6][address & 0x3F];
}

fn magnitude(operand: u32) u32 {
    // mask the sign bit, if 0/positive return magnitude portion
    if ((operand & 0x80000000) == 0) return operand & 0x7FFFFFFF;

    // else

    // 1. Get the complement (flip bits by using ~)
    // 2. Complete the two's complement by adding 1
    // 3. Mask to get magnitude
    return (~(operand & 0x7FFFFFFF) + 1) & 0x7FFFFFFF;
}

pub fn add(drum: *Drum, address: u12) !void {
    const operand = drum.memory[address >> 6][address & 0x3F];

    // check for overflows, which an only occur when the signs are the same

    // xor the bits, then mask all but the sign bit to see if 0 for same sign
    if (((drum.accumulator ^ operand) & 0x80000000) == 0) {
        const accumulator_magnitude = magnitude(drum.accumulator);
        const opperand_mag = magnitude(operand);
        if (accumulator_magnitude + opperand_mag >= 0x80000000) return Error.Overflow;
    }

    drum.accumulator +%= operand;
}

// TODO: add subtract by negating the operand and then adding

pub fn main() !void {
    // var drum = std.mem.zeroes(Drum);
}

// TODO: test addition (and then subtraction)

test "test add" {}
